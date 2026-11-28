package deckers.thibault.aves.channel.calls

import android.app.Activity
import android.app.ActivityManager
import android.app.KeyguardManager
import android.app.admin.DevicePolicyManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import deckers.thibault.aves.channel.calls.Coresult.Companion.safe
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler

/**
 * Snoop Gallery: "Modo Privativo".
 *
 * Pins the app with the platform lock task API (`Activity.startLockTask`), so while it is active
 * the user cannot go home, open recents or pull the notification shade, notifications are not
 * shown and the status bar is hidden. `FLAG_SECURE` is applied on top of it, blocking screenshots,
 * screen recording and the recents thumbnail.
 *
 * Android requires "Screen pinning" (`lock_to_app_enabled`) to be enabled for apps that are not
 * device owner; when it is off the platform silently ignores `startLockTask`, so the caller can
 * ask for [STATUS_NEEDS_PINNING] and send the user to the system settings.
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
            "pin" -> safe(call, result) { _, res -> res.success(pin()) }
            "pinningEnabled" -> safe(call, result) { _, res -> res.success(pinningEnabled()) }
            "openPinningSettings" -> safe(call, result) { _, res ->
                openPinningSettings()
                res.success(true)
            }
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

    /**
     * Turns the mode on: blocks captures and requests the system to pin the app, which is what
     * actually keeps home/recents/notifications away. The reply tells the caller whether the
     * request could be made: [STATUS_REQUESTED], [STATUS_NEEDS_PINNING] or [STATUS_UNSUPPORTED].
     */
    private fun enter(): String {
        setSecure(true)
        locked = true
        return requestPinning()
    }

    /** Retries just the pinning request, for when the user enables it in the system settings. */
    private fun pin(): String = requestPinning()

    private fun requestPinning(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return STATUS_UNSUPPORTED
        if (!pinningEnabled()) return STATUS_NEEDS_PINNING
        try {
            // pinned mode hides the status bar and suppresses notifications on its own
            if (!isPinned()) activity.startLockTask()
        } catch (_: Exception) {
            return STATUS_ERROR
        }
        return STATUS_REQUESTED
    }

    private fun exit(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            try {
                if (isPinned()) activity.stopLockTask()
            } catch (_: Exception) {
                // not pinned: nothing to release
            }
        }
        setSecure(false)
        locked = false
        return true
    }

    private fun status(): Map<String, Any?> = mapOf(
        "locked" to locked,
        "pinned" to isPinned(),
        "pinningEnabled" to pinningEnabled(),
    )

    /** Whether the OS is currently keeping this app pinned (lock task mode). */
    private fun isPinned(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return false
        return try {
            val manager = activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                manager.lockTaskModeState != ActivityManager.LOCK_TASK_MODE_NONE
            } else {
                @Suppress("DEPRECATION")
                manager.isInLockTaskMode
            }
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Screen pinning (`Settings > Security > Screen pinning`). Apps allowlisted by a device owner
     * can pin without it; everyone else needs the toggle on.
     */
    private fun pinningEnabled(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return false
        try {
            val dpm = activity.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
            if (dpm.isLockTaskPermitted(activity.packageName)) return true
        } catch (_: Exception) {
            // no device owner on the device
        }
        return try {
            Settings.Secure.getInt(activity.contentResolver, PINNING_SETTING, 0) != 0
        } catch (_: Exception) {
            false
        }
    }

    private fun openPinningSettings() {
        try {
            val intent = Intent(Settings.ACTION_SECURITY_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
        } catch (_: Exception) {
            try {
                val intent = Intent(Settings.ACTION_SETTINGS)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
            } catch (_: Exception) {
                // no settings app available
            }
        }
    }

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

        const val STATUS_REQUESTED = "requested"
        const val STATUS_NEEDS_PINNING = "needs-pinning"
        const val STATUS_UNSUPPORTED = "unsupported"
        const val STATUS_ERROR = "error"

        private const val PINNING_SETTING = "lock_to_app_enabled"

        var current: SnoopLockHandler? = null
            private set

        fun onCredentialResult(resultCode: Int) {
            current?.onCredentialResult(resultCode)
        }
    }
}