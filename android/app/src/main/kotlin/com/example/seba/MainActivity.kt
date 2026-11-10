package com.example.seba

import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val ringtonePickerRequestCode = 5142
    private var ringtonePickerResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.seba/notification_sounds",
        ).setMethodCallHandler { call, result ->
            if (call.method != "pickNotificationSound") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            if (ringtonePickerResult != null) {
                result.error("picker_in_progress", "A ringtone picker is already open.", null)
                return@setMethodCallHandler
            }

            val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "اختيار نغمة الإشعار")
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                putExtra(
                    RingtoneManager.EXTRA_RINGTONE_DEFAULT_URI,
                    RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                )
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, true)

                val currentUri = call.argument<String>("currentUri")
                if (currentUri != null) {
                    putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(currentUri))
                }
            }

            ringtonePickerResult = result
            try {
                startActivityForResult(intent, ringtonePickerRequestCode)
            } catch (error: Exception) {
                ringtonePickerResult = null
                result.error("picker_unavailable", "Could not open the system ringtone picker.", error.message)
            }
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != ringtonePickerRequestCode) return

        val result = ringtonePickerResult ?: return
        ringtonePickerResult = null
        if (resultCode != RESULT_OK) {
            result.success(null)
            return
        }

        val selectedUri = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        if (selectedUri == null) {
            result.success(mapOf("sound" to "silent", "title" to "بدون صوت"))
            return
        }

        val defaultUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        if (selectedUri == defaultUri) {
            result.success(mapOf("sound" to "default", "title" to "نغمة الجهاز الافتراضية"))
            return
        }

        val title = RingtoneManager.getRingtone(this, selectedUri)?.getTitle(this)
            ?: "نغمة من الجهاز"
        result.success(mapOf("sound" to selectedUri.toString(), "title" to title))
    }
}
