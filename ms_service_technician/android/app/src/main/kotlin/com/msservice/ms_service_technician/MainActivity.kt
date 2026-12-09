package com.msservice.ms_service_technician

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.msservice.ms_service_technician/upi"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchUpi" -> {
                    val uriString = call.argument<String>("uri")
                    val packageName = call.argument<String>("package")

                    if (uriString.isNullOrEmpty()) {
                        result.error("INVALID_URI", "UPI URI cannot be empty", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val parsedUri = Uri.parse(uriString)
                        val intent = Intent(Intent.ACTION_VIEW, parsedUri)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

                        if (!packageName.isNullOrEmpty()) {
                            intent.setPackage(packageName)
                            try {
                                startActivity(intent)
                                result.success(true)
                                return@setMethodCallHandler
                            } catch (e: Exception) {
                                // If PhonePe package fails with upi:// scheme, try phonepe:// deep link
                                if (packageName == "com.phonepe.app") {
                                    try {
                                        val phonePeUriString = uriString.replace("upi://pay", "phonepe://pay")
                                        val phonePeIntent = Intent(Intent.ACTION_VIEW, Uri.parse(phonePeUriString))
                                        phonePeIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                        phonePeIntent.setPackage("com.phonepe.app")
                                        startActivity(phonePeIntent)
                                        result.success(true)
                                        return@setMethodCallHandler
                                    } catch (_: Exception) {}
                                }

                                // Specific app not installed or failed; fallback to system chooser
                                val fallbackIntent = Intent(Intent.ACTION_VIEW, parsedUri)
                                fallbackIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                val chooser = Intent.createChooser(fallbackIntent, "Pay via UPI (GPay / PhonePe / Paytm)")
                                chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(chooser)
                                result.success(true)
                                return@setMethodCallHandler
                            }
                        } else {
                            val chooser = Intent.createChooser(intent, "Pay via UPI (GPay / PhonePe / Paytm)")
                            chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(chooser)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.error("LAUNCH_FAILED", e.localizedMessage, null)
                    }
                }
                "isAppInstalled" -> {
                    val packageName = call.argument<String>("package")
                    if (packageName.isNullOrEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        context.packageManager.getPackageInfo(packageName, 0)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
