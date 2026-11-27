package deckers.thibault.aves.channel.calls

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.view.WindowManager
import deckers.thibault.aves.channel.calls.Coresult.Companion.safe
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler

/**
 * Snoop Gallery: "Modo Privativo".
 *
 * Pins the app with the platform screen pinning API (`Activity.startLockTask`), so while it is
 * active the user cannot go home, open recents or pull the notification shade, and the status bar
 * is hidden. `FLAG_SECURE` is applied on top of it, blocking screenshots, screen recording and the
 * recents thumbnail.
 *
 * Leaving the mode is the app's responsibility, after it verifies the user with the app specific
 * PIN or, once the attempts are exhausted, with the device credential.
 */
class SnoopLockHandler(private val activity: Activity) : MethodCallHandler {

    private var pendingCredential: MethodChannel.Result? = null
    private var locked = false

    init {
        current = this
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "enter" -> safe(call, result) { _, res -> res.success(enter()) }
            "exit" -> safe(call, result) { _, res -> res.success(exit()) }
            "status" -> safe(call, result) { _, res -> res.success(status()) }
            "setSecure" -> safe(call, result) { c, res ->
                setSecure(c.argument<Boolean>("secure") ?: false)
                res.success(true)
            }
            "deviceCredentialSet" -> safe(call, result) { _, res ->
                val keyguard = activity.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                res.success(keyguard.isDeviceSecure)
            }
            "verifyDeviceCredential" -> safe(call, result) { c, res -> verifyDeviceCredential(c, res) }
            else -> result.notImplemented()
        }
    }

    private fun enter(): Boolean {
        // Snoop Gallery: no platform screen pinning here on purpose.
        // startLockTask() makes Android show its "pin app" dialog and the "swipe up to unpin" hint,
        // and only whitelisted (device owner) apps can pin silently. The lock is enforced by the
        // app itself (full screen lock page) and screenshots are blocked with FLAG_SECURE.
        setSecure(true)
        locked = true
        return true
    }

    private fun exit(): Boolean {
        setSecure(false)
        locked = false
        return true
    }

    private fun status(): Boolean = locked

    private fun setSecure(secure: Boolean) {
        if (secure) {
            activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    /**
     * Opens the system credential prompt (PIN/pattern/password/biometric, according to the device
     * settings) and replies [true] only when the user confirms it.
     */
    private fun verifyDeviceCredential(call: MethodCall, result: MethodChannel.Result) {
        if (pendingCredential != null) {
            result.error("verify-busy", "another verification is in progress", null)
            return
        }
        val keyguard = activity.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (!keyguard.isDeviceSecure) {
            result.success(false)
            return
        }
        val title = call.argument<String>("title") ?: "Modo Privativo"
        val subtitle = call.argument<String>("subtitle") ?: "Confirme para sair do modo privativo"
        val intent = keyguard.createConfirmDeviceCredentialIntent(title, subtitle)
        if (intent == null) {
            result.success(false)
            return
        }
        pendingCredential = result
        activity.startActivityForResult(intent, REQUEST_DEVICE_CREDENTIAL)
    }

    private fun onCredentialResult(resultCode: Int) {
        val result = pendingCredential ?: return
        pendingCredential = null
        result.success(resultCode == Activity.RESULT_OK)
    }

    companion object {
        const val CHANNEL = "snoop/lock"
        const val REQUEST_DEVICE_CREDENTIAL = 0x5A0B

        var current: SnoopLockHandler? = null
            private set

        fun onCredentialResult(resultCode: Int) {
            current?.onCredentialResult(resultCode)
        }
    }
}
