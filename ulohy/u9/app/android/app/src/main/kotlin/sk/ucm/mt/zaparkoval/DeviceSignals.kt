package sk.ucm.mt.zaparkoval

import android.content.ComponentName
import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import com.nothing.ketchum.Common
import com.nothing.ketchum.Glyph
import com.nothing.ketchum.GlyphException
import com.nothing.ketchum.GlyphFrame
import com.nothing.ketchum.GlyphManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Signály zariadenia pre Flutter (kanál `zaparkoval/signals`):
 * Nothing Glyph (priebeh cesty k autu + blikanie), záložne blesk a vibrácie.
 *
 * Glyph SDK funguje len pre appku v popredí – Flutter preto otvára reláciu
 * pri vstupe na mapu (`glyphOpen`) a zatvára pri odchode (`glyphClose`).
 */
class DeviceSignals(private val context: Context) : MethodChannel.MethodCallHandler {
    private val tag = "DeviceSignals"
    private val main = Handler(Looper.getMainLooper())

    private var gm: GlyphManager? = null
    private var device: String? = null
    private var connected = false
    private var registered = false
    private var sessionOpen = false
    private var lastError: String? = null

    fun init() {
        if (Build.VERSION.SDK_INT < 33) {
            lastError = "Glyph SDK vyžaduje Android 13+"
            return
        }
        device = when {
            Common.is25111() -> Glyph.DEVICE_25111 // Phone (4a)
            Common.is25131() -> Glyph.DEVICE_25131 // Phone (4b)
            Common.is24111() -> Glyph.DEVICE_24111 // Phone (3a) / (3a) Pro
            Common.is23113() -> Glyph.DEVICE_23113 // Phone (2a) Plus
            Common.is23111() -> Glyph.DEVICE_23111 // Phone (2a)
            Common.is22111() -> Glyph.DEVICE_22111 // Phone (2)
            Common.is20111() -> Glyph.DEVICE_20111 // Phone (1)
            else -> null
        }
        if (device == null) {
            lastError = "Telefón nemá Glyph (nie je Nothing alebo ho SDK nepozná)"
            return
        }
        try {
            val manager = GlyphManager.getInstance(context.applicationContext)
            gm = manager
            manager.init(object : GlyphManager.Callback {
                override fun onServiceConnected(name: ComponentName) {
                    connected = true
                    registered = manager.register(device)
                    if (!registered) lastError = "Glyph register($device) zlyhal"
                    Log.i(tag, "Glyph pripojený, device=$device registered=$registered")
                }

                override fun onServiceDisconnected(name: ComponentName) {
                    connected = false
                    sessionOpen = false
                }
            })
        } catch (t: Throwable) {
            lastError = "Glyph init: $t"
            Log.w(tag, lastError!!)
        }
    }

    fun dispose() {
        closeSession()
        try {
            gm?.unInit()
        } catch (_: Throwable) {
        }
        gm = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "glyphStatus" -> result.success(
                    mapOf(
                        "device" to device,
                        "connected" to connected,
                        "registered" to registered,
                        "sessionOpen" to sessionOpen,
                        "error" to lastError,
                    )
                )

                "glyphOpen" -> result.success(openSession())
                "glyphClose" -> {
                    closeSession(); result.success(null)
                }

                "glyphProgress" -> {
                    val manager = readyManager() ?: return result.success(false)
                    val percent = (call.argument<Int>("percent") ?: 0).coerceIn(0, 100)
                    manager.displayProgress(manager.getGlyphFrameBuilder().buildChannelA().build(), percent)
                    result.success(true)
                }

                "glyphBlink" -> {
                    val manager = readyManager() ?: return result.success(false)
                    val frame: GlyphFrame = manager.getGlyphFrameBuilder()
                        .buildChannelA()
                        .buildPeriod(call.argument<Int>("periodMs") ?: 700)
                        .buildCycles(call.argument<Int>("cycles") ?: 20)
                        .buildInterval(0)
                        .build()
                    manager.animate(frame)
                    result.success(true)
                }

                "glyphOff" -> {
                    gm?.turnOff(); result.success(null)
                }

                "torchBlink" -> result.success(torchBlink(call.argument<Int>("times") ?: 6))
                "vibrate" -> {
                    val pattern = call.argument<List<Int>>("pattern") ?: listOf(0, 300)
                    vibrate(pattern.map { it.toLong() }.toLongArray()); result.success(null)
                }

                else -> result.notImplemented()
            }
        } catch (e: GlyphException) {
            lastError = "Glyph: ${e.message}"
            result.success(false)
        } catch (t: Throwable) {
            result.error("signals", t.toString(), null)
        }
    }

    private fun readyManager(): GlyphManager? =
        gm.takeIf { connected && registered && sessionOpen }

    private fun openSession(): Boolean {
        val manager = gm ?: return false
        if (!connected || !registered) return false
        if (sessionOpen) return true
        return try {
            manager.openSession()
            sessionOpen = true
            true
        } catch (e: GlyphException) {
            // Najčastejšie: nie je zapnutý vývojársky režim Glyph
            // (adb shell settings put global nt_glyph_interface_debug_enable 1).
            lastError = "openSession: ${e.message}"
            false
        }
    }

    private fun closeSession() {
        val manager = gm ?: return
        if (!sessionOpen) return
        try {
            manager.turnOff()
            manager.closeSession()
        } catch (_: GlyphException) {
        }
        sessionOpen = false
    }

    /** Blikne bleskom fotoaparátu – funguje na každom telefóne s bleskom. */
    private fun torchBlink(times: Int): Boolean {
        val cm = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val id = cm.cameraIdList.firstOrNull {
            cm.getCameraCharacteristics(it).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        } ?: return false
        for (i in 0 until times * 2) {
            main.postDelayed({
                try {
                    cm.setTorchMode(id, i % 2 == 0)
                } catch (_: Throwable) {
                }
            }, i * 250L)
        }
        main.postDelayed({
            try {
                cm.setTorchMode(id, false)
            } catch (_: Throwable) {
            }
        }, times * 500L)
        return true
    }

    private fun vibrate(pattern: LongArray) {
        val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= 31) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
    }
}
