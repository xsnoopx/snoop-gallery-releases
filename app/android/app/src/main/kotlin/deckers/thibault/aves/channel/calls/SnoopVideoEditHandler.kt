package deckers.thibault.aves.channel.calls

import android.content.ContentValues
import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log
import androidx.core.net.toUri
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.C
import androidx.media3.common.audio.SpeedProvider
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import deckers.thibault.aves.channel.calls.Coresult.Companion.safeSuspend
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import java.io.File
import java.io.FileInputStream
import java.nio.ByteBuffer
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * Snoop Gallery: corte e velocidade de video.
 *
 * - corte puro (velocidade 1x) remuxa as trilhas com MediaExtractor/MediaMuxer,
 *   entao e instantaneo e sem perda de qualidade;
 * - com velocidade diferente de 1x o arquivo e recodificado pelo Transformer do
 *   AndroidX Media3.
 *
 * O resultado entra na galeria pela MediaStore, em Movies/Snoop Gallery.
 */
class SnoopVideoEditHandler(private val context: Context) : MethodCallHandler {
    private val mainScope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    companion object {
        const val CHANNEL = "snoop/video_edit"
        private const val LOG_TAG = "SnoopVideoEdit"
        private const val ALBUM = "Snoop Gallery"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "edit" -> mainScope.launch { safeSuspend(call, result, ::edit) }
            else -> result.notImplemented()
        }
    }

    private suspend fun edit(call: MethodCall, result: MethodChannel.Result) {
        val source = call.argument<String>("uri")?.toUri()
            ?: throw IllegalArgumentException("missing uri")
        val startMs = (call.argument<Number>("startMs") ?: 0).toLong()
        val endMs = (call.argument<Number>("endMs") ?: 0).toLong()
        val speed = (call.argument<Number>("speed") ?: 1).toFloat()
        val mute = call.argument<Boolean>("mute") ?: false
        val displayName = call.argument<String>("name") ?: "snoop_video"

        val temp = File(context.cacheDir, "snoop_edit_" + System.currentTimeMillis() + ".mp4")
        if (temp.exists()) temp.delete()

        try {
            if (speed > 0f && speed != 1f) {
                transform(source, startMs, endMs, speed, mute, temp)
            } else {
                remux(source, startMs, endMs, mute, temp)
            }
            Log.i(LOG_TAG, "exported bytes=" + temp.length())
            result.success(publish(temp, displayName)?.toString())
        } finally {
            temp.delete()
        }
    }

    /** Fast, lossless trim: copies the samples between [startMs] and [endMs]. */
    private fun remux(source: Uri, startMs: Long, endMs: Long, mute: Boolean, out: File) {
        val extractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        try {
            extractor.setDataSource(context, source, null)
            muxer = MediaMuxer(out.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val startUs = startMs.coerceAtLeast(0L) * 1000
            val endUs = if (endMs > startMs) endMs * 1000 else Long.MAX_VALUE
            val tracks = mutableListOf<Pair<Int, Int>>()
            for (i in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(i)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: continue
                if (!mime.startsWith("video/") && !mime.startsWith("audio/")) continue
                if (mute && mime.startsWith("audio/")) continue
                tracks.add(i to muxer.addTrack(format))
            }
            if (tracks.isEmpty()) throw IllegalStateException("no track to export")
            muxer.start()
            val buffer = ByteBuffer.allocateDirect(4 * 1024 * 1024)
            val info = MediaCodec.BufferInfo()
            tracks.forEach { (srcTrack, dstTrack) ->
                extractor.selectTrack(srcTrack)
                extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
                while (true) {
                    buffer.clear()
                    val size = extractor.readSampleData(buffer, 0)
                    if (size < 0) break
                    val timeUs = extractor.sampleTime
                    if (timeUs > endUs) break
                    info.offset = 0
                    info.size = size
                    info.presentationTimeUs = (timeUs - startUs).coerceAtLeast(0L)
                    info.flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) MediaCodec.BUFFER_FLAG_KEY_FRAME else 0
                    muxer.writeSampleData(dstTrack, buffer, info)
                    if (!extractor.advance()) break
                }
                extractor.unselectTrack(srcTrack)
            }
        } finally {
            try {
                muxer?.stop()
            } catch (e: Exception) {
                Log.w(LOG_TAG, "muxer stop failed", e)
            }
            muxer?.release()
            extractor.release()
        }
    }

    private suspend fun transform(source: Uri, startMs: Long, endMs: Long, speed: Float, mute: Boolean, out: File) {
        val clipping = MediaItem.ClippingConfiguration.Builder()
            .setStartPositionMs(startMs.coerceAtLeast(0L))
        if (endMs > startMs) clipping.setEndPositionMs(endMs)
        val item = MediaItem.Builder()
            .setUri(source)
            .setClippingConfiguration(clipping.build())
            .build()
        val builder = EditedMediaItem.Builder(item)
        builder.setSpeed(object : SpeedProvider {
            override fun getSpeed(timeUs: Long) = speed

            override fun getNextSpeedChangeTimeUs(timeUs: Long) = C.TIME_UNSET
        })
        if (mute) builder.setRemoveAudio(true)
        val edited = builder.build()

        suspendCancellableCoroutine { cont ->
            val transformer = Transformer.Builder(context)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                        if (cont.isActive) cont.resume(Unit)
                    }

                    override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                        Log.e(LOG_TAG, "export failed", exportException)
                        if (cont.isActive) cont.resumeWithException(exportException)
                    }
                })
                .build()
            try {
                transformer.start(edited, out.absolutePath)
            } catch (e: Exception) {
                if (cont.isActive) cont.resumeWithException(e)
                return@suspendCancellableCoroutine
            }
            cont.invokeOnCancellation { transformer.cancel() }
        }
    }

    private fun publish(file: File, displayName: String): Uri? {
        val resolver = context.contentResolver
        val name = if (displayName.endsWith(".mp4")) displayName else displayName + ".mp4"
        val values = ContentValues().apply {
            put(MediaStore.Video.Media.DISPLAY_NAME, name)
            put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Video.Media.RELATIVE_PATH, "Movies/" + ALBUM)
                put(MediaStore.Video.Media.IS_PENDING, 1)
            }
        }
        val uri = resolver.insert(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        try {
            val sink = resolver.openOutputStream(uri) ?: throw IllegalStateException("no output stream")
            sink.use { out -> FileInputStream(file).use { it.copyTo(out) } }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val clear = ContentValues().apply { put(MediaStore.Video.Media.IS_PENDING, 0) }
                resolver.update(uri, clear, null, null)
            }
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        return uri
    }
}
