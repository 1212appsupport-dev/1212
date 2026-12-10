package com.example.app_1212

import android.net.Uri
import android.content.Intent
import android.content.ActivityNotFoundException
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("messages", "1212 messages", NotificationManager.IMPORTANCE_HIGH)
            )
        }
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app_1212/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method != "openSettings") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                } else {
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                }
                try {
                    startActivity(intent)
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                } catch (_: SecurityException) {
                    result.success(false)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app_1212/support")
            .setMethodCallHandler { call, result ->
                val email = call.argument<String>("email")
                if (call.method != "composeEmail" || email != "1212app.support@gmail.com") {
                    result.notImplemented()
                } else {
                    val uri = Uri.parse("mailto:" + Uri.encode(email, "@") +
                        "?subject=" + Uri.encode(call.argument<String>("subject") ?: "1212 Support") +
                        "&body=" + Uri.encode(call.argument<String>("body") ?: ""))
                    try { startActivity(Intent(Intent.ACTION_SENDTO, uri)); result.success(true) }
                    catch (_: ActivityNotFoundException) { result.success(false) }
                    catch (_: SecurityException) { result.success(false) }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app_1212/photo_recognition")
            .setMethodCallHandler { call, result ->
                if (call.method != "classifyPhoto") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                if (path.isNullOrEmpty()) {
                    result.error("invalid_photo", "Photo path is missing", null)
                    return@setMethodCallHandler
                }
                val labeler = ImageLabeling.getClient(
                    ImageLabelerOptions.Builder().setConfidenceThreshold(0.65f).build()
                )
                try {
                    val image = InputImage.fromFilePath(this, Uri.fromFile(File(path)))
                    labeler.process(image)
                        .addOnSuccessListener { labels ->
                            labeler.close()
                            val detected = labels.sortedByDescending { it.confidence }.map { it.text }
                            val reader = TextRecognition.getClient(ChineseTextRecognizerOptions.Builder().build())
                            reader.process(image)
                                .addOnSuccessListener { text ->
                                    result.success(detected + text.textBlocks.map { "text:" + it.text })
                                }
                                .addOnFailureListener { result.success(detected) }
                                .addOnCompleteListener { reader.close() }
                        }
                        .addOnFailureListener { error ->
                            result.error("photo_recognition_failed", error.message, null)
                            labeler.close()
                        }
                } catch (error: Exception) {
                    labeler.close()
                    result.error("photo_recognition_failed", error.message, null)
                }
            }
    }
}
