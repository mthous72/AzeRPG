package io.github.mthous72.azerpg

import android.app.ActivityManager
import android.content.Context
import android.net.ConnectivityManager
import android.os.Build
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // What the device has to spare, for the on-device voice (#898):
        // total memory, free storage and whether the network is metered.
        // And its CPU types, so an update links the matching APK (#1015).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "azerpg/device_capacity")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "totalRam" -> {
                            val info = ActivityManager.MemoryInfo()
                            (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager)
                                .getMemoryInfo(info)
                            result.success(info.totalMem)
                        }
                        "freeStorage" -> {
                            var dir = File(call.arguments as? String ?: filesDir.path)
                            while (!dir.exists() && dir.parentFile != null) {
                                dir = dir.parentFile!!
                            }
                            result.success(StatFs(dir.path).availableBytes)
                        }
                        "isMetered" -> {
                            val manager =
                                getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                            result.success(manager.isActiveNetworkMetered)
                        }
                        "supportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("capacity", e.message, null)
                }
            }
    }
}
