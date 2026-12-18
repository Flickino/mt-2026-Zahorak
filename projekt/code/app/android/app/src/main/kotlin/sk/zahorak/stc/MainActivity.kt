package sk.zahorak.stc

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    /** Balík aplikácie, z ktorej nás práve presmeroval zámok. */
    private var lockedApp: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        lockedApp = intent?.getStringExtra(AppLockService.EXTRA_LOCKED_APP)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "stc/app_lock")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        getSharedPreferences(AppLockService.PREFS, Context.MODE_PRIVATE).edit()
                            .putBoolean("enabled", call.argument<Boolean>("enabled") ?: false)
                            .putStringSet("packages", call.argument<List<String>>("packages")?.toSet() ?: emptySet())
                            .putString("metDay", call.argument<String>("metDay") ?: "")
                            .putInt("remaining", call.argument<Int>("remaining") ?: 0)
                            .apply()
                        result.success(null)
                    }
                    "isServiceEnabled" -> result.success(isServiceEnabled())
                    "openServiceSettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }
                    "installedApps" -> result.success(installedApps())
                    "takeLockedApp" -> {
                        result.success(lockedApp?.let { AppLockService.label(this, it) })
                        lockedApp = null
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(AppLockService.EXTRA_LOCKED_APP)?.let { lockedApp = it }
    }

    private fun isServiceEnabled(): Boolean {
        val am = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        return am.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            .any {
                it.resolveInfo.serviceInfo.packageName == packageName &&
                    it.resolveInfo.serviceInfo.name == AppLockService::class.java.name
            }
    }

    private fun installedApps(): Map<String, String> {
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return packageManager.queryIntentActivities(launcher, 0)
            .map { it.activityInfo.packageName to it.loadLabel(packageManager).toString() }
            .filter { it.first != packageName }
            .sortedBy { it.second.lowercase() }
            .toMap()
    }
}
