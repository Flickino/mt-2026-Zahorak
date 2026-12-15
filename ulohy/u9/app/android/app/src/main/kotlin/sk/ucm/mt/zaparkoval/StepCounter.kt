package sk.ucm.mt.zaparkoval

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.SystemClock
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Krokomer: hardvérový senzor TYPE_STEP_COUNTER (kroky od zapnutia telefónu).
 *
 * `zaparkoval/steps` (metódy): `status`, `requestPermission`.
 * `zaparkoval/steps/stream` (udalosti): {steps, bootTimeMs} pri každej zmene.
 * Senzor beží len kým Flutter stream počúva – ako GPS na mape.
 */
class StepCounter(
    private val context: Context,
    private val activity: () -> Activity?,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val REQUEST_CODE = 4711
    }

    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val sensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
    private var listener: SensorEventListener? = null
    private var pendingPermission: MethodChannel.Result? = null

    private fun granted(): Boolean =
        Build.VERSION.SDK_INT < 29 ||
            context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) ==
            PackageManager.PERMISSION_GRANTED

    /** Čas zapnutia telefónu – po reštarte sa počítadlo krokov nuluje. */
    private fun bootTimeMs(): Long = System.currentTimeMillis() - SystemClock.elapsedRealtime()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(
                mapOf("available" to (sensor != null), "granted" to granted())
            )

            "requestPermission" -> {
                val a = activity()
                if (granted() || Build.VERSION.SDK_INT < 29 || a == null) {
                    result.success(granted())
                } else {
                    pendingPermission = result
                    a.requestPermissions(arrayOf(Manifest.permission.ACTIVITY_RECOGNITION), REQUEST_CODE)
                }
            }

            else -> result.notImplemented()
        }
    }

    /** Volá MainActivity z onRequestPermissionsResult. */
    fun onPermissionResult(grantResults: IntArray) {
        pendingPermission?.success(
            grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        )
        pendingPermission = null
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val s = sensor
        if (s == null || !granted()) {
            events.error("steps", if (s == null) "Telefón nemá krokomer" else "Krokomer nie je povolený", null)
            return
        }
        val l = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                events.success(mapOf("steps" to e.values[0].toLong(), "bootTimeMs" to bootTimeMs()))
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        listener = l
        sensorManager.registerListener(l, s, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        listener?.let { sensorManager.unregisterListener(it) }
        listener = null
    }
}
