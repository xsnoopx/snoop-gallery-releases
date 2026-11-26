package deckers.thibault.aves.channel.calls

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import deckers.thibault.aves.channel.calls.Coresult.Companion.safe
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import java.io.File

/**
 * Snoop Gallery: atualização pelo próprio app.
 *
 * O APK novo é baixado pelo Dart e o app chama `install` com o caminho do arquivo.
 * O arquivo é compartilhado com o instalador do Android via FileProvider, e o app
 * verifica antes se tem permissão para instalar apps desconhecidos.
 */
class SnoopUpdateHandler(private val activity: Activity) : MethodCallHandler {

    companion object {
        const val CHANNEL = "snoop/update"
        private const val AUTHORITY_SUFFIX = ".snoopfileprovider"
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canInstall" -> safe(call, result) { _, res -> res.success(canInstall()) }
            "openInstallSettings" -> safe(call, result) { _, res -> res.success(openInstallSettings()) }
            "install" -> safe(call, result) { c, res -> res.success(install(c.argument<String>("path"))) }
            else -> result.notImplemented()
        }
    }

    private fun canInstall(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return activity.packageManager.canRequestPackageInstalls()
    }

    private fun openInstallSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}"))
            activity.startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun install(path: String?): String {
        if (path.isNullOrEmpty()) return "invalid"
        val file = File(path)
        if (!file.exists()) return "missing"
        if (!canInstall()) {
            openInstallSettings()
            return "permission_required"
        }
        return try {
            val uri = FileProvider.getUriForFile(activity, activity.packageName + AUTHORITY_SUFFIX, file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            "ok"
        } catch (e: Exception) {
            "error"
        }
    }
}
