package sk.zahorak.stc

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.accessibility.AccessibilityEvent
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Zámok aplikácií: keď sa do popredia dostane vybraná aplikácia a denný cieľ
 * klikov ešte nie je splnený, vráti používateľa na plochu, ukáže notifikáciu
 * a otvorí STC.
 *
 * Stav zapisuje Flutter cez kanál `stc/app_lock` (MainActivity). Deň splnenia
 * sa porovnáva s dneškom priamo tu, takže o polnoci zámok platí znova aj bez
 * otvorenia appky.
 */
class AppLockService : AccessibilityService() {

    private val handler = Handler(Looper.getMainLooper())
    private var lastPkg: String? = null
    private var lastAt = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || !isLocked(this, pkg)) return
        // Jedno otvorenie aplikácie pošle viac udalostí – reagujeme raz.
        val now = SystemClock.elapsedRealtime()
        if (pkg == lastPkg && now - lastAt < 1500) return
        lastPkg = pkg
        lastAt = now

        performGlobalAction(GLOBAL_ACTION_HOME)
        showNotification(pkg)
        // Plocha sa otvára asynchrónne – keby sme STC spustili hneď, plocha ho prekryje
        // (overené na telefóne: HOME prišiel 13 ms po štarte STC).
        handler.postDelayed({ startActivity(openStc(this, pkg)) }, 400)
    }

    private fun showNotification(pkg: String) {
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Zámok aplikácií", NotificationManager.IMPORTANCE_HIGH)
            )
        }
        val remaining = getSharedPreferences(PREFS, Context.MODE_PRIVATE).getInt("remaining", 0)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Aplikácia ${label(this, pkg)} je zamknutá")
            .setContentText("Najprv si odcvič denný cieľ – chýba ti ešte $remaining klikov.")
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(
                    this, 0, openStc(this, pkg),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            )
            .build()
        nm.notify(NOTIFICATION_ID, notification)
    }

    override fun onInterrupt() {}

    companion object {
        const val PREFS = "stc_app_lock"
        const val EXTRA_LOCKED_APP = "locked_app"
        private const val CHANNEL = "app_lock"
        private const val NOTIFICATION_ID = 7

        fun today(): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun isLocked(context: Context, pkg: String): Boolean {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return prefs.getBoolean("enabled", false) &&
                prefs.getString("metDay", "") != today() &&
                pkg in (prefs.getStringSet("packages", emptySet()) ?: emptySet())
        }

        fun openStc(context: Context, pkg: String): Intent =
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(EXTRA_LOCKED_APP, pkg)

        fun label(context: Context, pkg: String): String = try {
            val pm = context.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (e: PackageManager.NameNotFoundException) {
            pkg
        }
    }
}
