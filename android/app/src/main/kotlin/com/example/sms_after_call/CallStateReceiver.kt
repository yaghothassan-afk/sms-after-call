package com.example.sms_after_call

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager
import android.util.Log

/**
 * دریافت وضعیت تماس از سیستم.
 *
 * محدودیت مهم اندروید:
 * - وقتی پروسه اپ توسط سیستم کشته شده باشد (Force Stop یا کشتن پس‌زمینه)،
 *   این Receiver اجرا نمی‌شود یا دیر اجرا می‌شود.
 * - روی Android 10+ محدودیت‌های شدید پس‌زمینه وجود دارد.
 * - برای کارکرد مطمئن‌تر، کاربر باید اپ را در پس‌زمینه باز نگه دارد
 *   یا از سرویس پیش‌زمینه (Foreground Service) استفاده کند.
 * این قابلیت «تضمین‌شده در همه شرایط» نیست.
 */
class CallStateReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "CallStateReceiver"
        private var lastState = TelephonyManager.CALL_STATE_IDLE
        private var savedNumber: String? = null

        // callback از MainActivity برای ارسال رویداد به Flutter
        var eventCallback: ((String, String) -> Unit)? = null
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != TelephonyManager.ACTION_PHONE_STATE_CHANGED &&
            intent.action != Intent.ACTION_NEW_OUTGOING_CALL) {
            return
        }

        try {
            if (intent.action == Intent.ACTION_NEW_OUTGOING_CALL) {
                savedNumber = intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER)
                Log.d(TAG, "Outgoing call to: $savedNumber")
                return
            }

            val stateStr = intent.getStringExtra(TelephonyManager.EXTRA_STATE) ?: return
            val number = intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER) ?: savedNumber

            when (stateStr) {
                TelephonyManager.EXTRA_STATE_RINGING -> {
                    lastState = TelephonyManager.CALL_STATE_RINGING
                    if (!number.isNullOrBlank()) savedNumber = number
                    Log.d(TAG, "RINGING: $savedNumber")
                }
                TelephonyManager.EXTRA_STATE_OFFHOOK -> {
                    lastState = TelephonyManager.CALL_STATE_OFFHOOK
                    if (!number.isNullOrBlank()) savedNumber = number
                    Log.d(TAG, "OFFHOOK: $savedNumber")
                }
                TelephonyManager.EXTRA_STATE_IDLE -> {
                    if (lastState == TelephonyManager.CALL_STATE_OFFHOOK ||
                        lastState == TelephonyManager.CALL_STATE_RINGING) {
                        val finalNumber = savedNumber ?: number ?: ""
                        Log.d(TAG, "CALL ENDED: $finalNumber")
                        eventCallback?.invoke("call_ended", finalNumber)
                        // همچنین Intent به MainActivity در صورت زنده بودن
                        try {
                            val i = Intent(context, MainActivity::class.java).apply {
                                action = "com.example.sms_after_call.CALL_ENDED"
                                putExtra("number", finalNumber)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                            }
                            // فقط اگر اپ در حال اجرا باشد بهتر است؛ شروع Activity از پس‌زمینه در Android 10+ محدود است
                            // context.startActivity(i) — عمداً غیرفعال برای جلوگیری از باز شدن ناگهانی اپ
                        } catch (e: Exception) {
                            Log.e(TAG, "notify failed", e)
                        }
                    }
                    lastState = TelephonyManager.CALL_STATE_IDLE
                    savedNumber = null
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "onReceive error", e)
        }
    }
}
