package com.tojiksoft.trafaret

import android.content.ActivityNotFoundException
import android.content.Intent
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tj.trafaret/share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareToPackage") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                val pkg = call.argument<String>("package")
                val mime = call.argument<String>("mime") ?: "image/png"
                if (path == null || pkg == null) {
                    result.error("ARGS", "path and package are required", null)
                    return@setMethodCallHandler
                }
                result.success(shareToPackage(File(path), pkg, mime))
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tj.trafaret/display")
            .setMethodCallHandler { call, result ->
                if (call.method != "setPresentationMode") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                setPresentationMode(call.argument<Boolean>("on") ?: false)
                result.success(null)
            }
    }

    /** Full-screen number display: keep the screen on at full brightness. */
    private fun setPresentationMode(on: Boolean) {
        if (on) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        val lp = window.attributes
        lp.screenBrightness = if (on) {
            WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
        } else {
            WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        }
        window.attributes = lp
    }

    /** Returns false when the target app is not installed. */
    private fun shareToPackage(file: File, pkg: String, mime: String): Boolean {
        val launch = packageManager.getLaunchIntentForPackage(pkg) ?: return false
        if (launch.component == null) return false
        val uri = FileProvider.getUriForFile(this, "$packageName.exports", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = mime
            setPackage(pkg)
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }
}
