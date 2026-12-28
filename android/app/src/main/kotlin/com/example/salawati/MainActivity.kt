package com.example.salawati

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val store = PrayerStore(this)
        val alarms = PrayerAlarms(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "salawati/prayers")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "settings" -> result.success(store.settings().toMap())
                        "save" -> {
                            store.save(PrayerSettings.read(call.arguments as Map<*, *>))
                            result.success(alarms.restore())
                        }
                        "schedule" -> {
                            store.replace(
                                requireNotNull(call.argument<String>("governorate")),
                                requireNotNull(call.argument<List<String>>("events"))
                            )
                            result.success(alarms.restore())
                        }
                        "restore" -> result.success(alarms.restore())
                        "requestAccess" -> {
                            requestAccess(alarms.access())
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: RuntimeException) {
                    result.error("prayer_audio_unavailable", null, null)
                }
            }
    }

    private fun requestAccess(access: String) {
        val packageUri = Uri.parse("package:$packageName")
        if (access == "exact" && Build.VERSION.SDK_INT >= 31) {
            startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, packageUri))
        } else if (access == "notifications") {
            val permission = Manifest.permission.POST_NOTIFICATIONS
            val preferences = getPreferences(MODE_PRIVATE)
            if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(permission) !=
                android.content.pm.PackageManager.PERMISSION_GRANTED &&
                (!preferences.getBoolean("asked", false) ||
                    shouldShowRequestPermissionRationale(permission))
            ) {
                preferences.edit().putBoolean("asked", true).apply()
                requestPermissions(arrayOf(permission), 42)
            } else if (Build.VERSION.SDK_INT >= 26) {
                startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
            } else {
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri))
            }
        }
    }
}
