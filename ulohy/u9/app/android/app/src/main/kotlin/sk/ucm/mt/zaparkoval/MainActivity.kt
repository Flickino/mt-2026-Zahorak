package sk.ucm.mt.zaparkoval

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var signals: DeviceSignals? = null
    private var steps: StepCounter? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        signals = DeviceSignals(this).also {
            it.init()
            MethodChannel(messenger, "zaparkoval/signals").setMethodCallHandler(it)
        }
        steps = StepCounter(this) { this }.also {
            MethodChannel(messenger, "zaparkoval/steps").setMethodCallHandler(it)
            EventChannel(messenger, "zaparkoval/steps/stream").setStreamHandler(it)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == StepCounter.REQUEST_CODE) steps?.onPermissionResult(grantResults)
    }

    override fun onDestroy() {
        signals?.dispose()
        super.onDestroy()
    }
}
