package com.example.sms_after_call

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.PhoneStateListener
import android.telephony.SmsManager
import android.telephony.TelephonyManager
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val SMS_CHANNEL = "com.example.sms_after_call/sms"
    private val CALL_CHANNEL = "com.example.sms_after_call/call_events"
    private val TAG = "SmsAfterCall"

    private var callEventSink: EventChannel.EventSink? = null
    private var telephonyManager: TelephonyManager? = null
    private var lastState = TelephonyManager.CALL_STATE_IDLE
    private var incomingNumber: String? = null
    private var receiverRegistered = false

    private val phoneStateListener = object : PhoneStateListener() {
        @Deprecated("Deprecated in Java")
        override fun onCallStateChanged(state: Int, phoneNumber: String?) {
            handleCallState(state, phoneNumber)
        }
    }

    private fun handleCallState(state: Int, phoneNumber: String?) {
        when (state) {
            TelephonyManager.CALL_STATE_RINGING -> {
                incomingNumber = phoneNumber ?: incomingNumber
                lastState = state
            }
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                if (!phoneNumber.isNullOrBlank()) incomingNumber = phoneNumber
                lastState = state
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                if (lastState == TelephonyManager.CALL_STATE_OFFHOOK ||
                    lastState == TelephonyManager.CALL_STATE_RINGING) {
                    val number = incomingNumber ?: phoneNumber ?: ""
                    emitCallEnded(number)
                }
                lastState = state
                incomingNumber = null
            }
        }
    }

    private fun emitCallEnded(number: String) {
        Log.d(TAG, "emitCallEnded: $number")
        runOnUiThread {
            callEventSink?.success(
                mapOf(
                    "event" to "call_ended",
                    "number" to number,
                    "timestamp" to System.currentTimeMillis()
                )
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        CallStateReceiver.eventCallback = { event, number ->
            if (event == "call_ended") emitCallEnded(number)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "sendDirectSms" -> {
                    val number = call.argument<String>("number")
                    val message = call.argument<String>("message")
                    if (number.isNullOrBlank() || message.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "شماره یا متن پیام خالی است", null)
                        return@setMethodCallHandler
                    }
                    if (!hasSmsPermission()) {
                        result.error("NO_PERMISSION", "مجوز SEND_SMS داده نشده است", null)
                        return@setMethodCallHandler
                    }
                    try {
                        sendSms(number, message)
                        result.success(true)
                    } catch (e: SecurityException) {
                        result.error("SECURITY", "امنیت سیستم مانع ارسال شد: ${e.message}", null)
                    } catch (e: Exception) {
                        result.error("SEND_FAILED", e.message ?: "خطای ناشناخته", null)
                    }
                }
                "hasSmsPermission" -> result.success(hasSmsPermission())
                "hasPhonePermission" -> result.success(hasPhonePermission())
                "startCallListener" -> {
                    startCallListener()
                    registerPhoneReceiver()
                    result.success(true)
                }
                "stopCallListener" -> {
                    stopCallListener()
                    unregisterPhoneReceiver()
                    result.success(true)
                }
                "getBackgroundLimitationNote" -> {
                    result.success(
                        "تشخیص تماس در پس‌زمینه وقتی اپ توسط سیستم یا کاربر Force Stop شود " +
                        "تضمین نمی‌شود. برای اطمینان بیشتر، اپ را در پس‌زمینه باز نگه دارید. " +
                        "محدودیت‌های Android 10+ اجازه اجرای آزاد در پس‌زمینه را نمی‌دهند."
                    )
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CALL_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    callEventSink = events
                    startCallListener()
                    registerPhoneReceiver()
                }
                override fun onCancel(arguments: Any?) {
                    stopCallListener()
                    unregisterPhoneReceiver()
                    callEventSink = null
                }
            }
        )
    }

    private fun hasSmsPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) ==
            PackageManager.PERMISSION_GRANTED

    private fun hasPhonePermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE) ==
            PackageManager.PERMISSION_GRANTED

    private fun sendSms(number: String, message: String) {
        val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            applicationContext.getSystemService(SmsManager::class.java)
                ?: throw IllegalStateException("SmsManager در دسترس نیست")
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }
        val parts = smsManager.divideMessage(message)
        if (parts != null && parts.size > 1) {
            smsManager.sendMultipartTextMessage(number, null, parts, null, null)
        } else {
            smsManager.sendTextMessage(number, null, message, null, null)
        }
    }

    private fun startCallListener() {
        if (!hasPhonePermission()) {
            Log.w(TAG, "READ_PHONE_STATE missing")
            return
        }
        telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        try {
            @Suppress("DEPRECATION")
            telephonyManager?.listen(phoneStateListener, PhoneStateListener.LISTEN_CALL_STATE)
        } catch (e: Exception) {
            Log.e(TAG, "startCallListener", e)
        }
    }

    private fun stopCallListener() {
        try {
            @Suppress("DEPRECATION")
            telephonyManager?.listen(phoneStateListener, PhoneStateListener.LISTEN_NONE)
        } catch (_: Exception) {}
    }

    private fun registerPhoneReceiver() {
        if (receiverRegistered) return
        try {
            val filter = IntentFilter().apply {
                addAction(TelephonyManager.ACTION_PHONE_STATE_CHANGED)
                addAction(Intent.ACTION_NEW_OUTGOING_CALL)
                priority = 1000
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(CallStateReceiver(), filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(CallStateReceiver(), filter)
            }
            receiverRegistered = true
        } catch (e: Exception) {
            Log.e(TAG, "registerPhoneReceiver", e)
        }
    }

    private fun unregisterPhoneReceiver() {
        if (!receiverRegistered) return
        try {
            unregisterReceiver(CallStateReceiver())
        } catch (_: Exception) {}
        receiverRegistered = false
    }

    override fun onDestroy() {
        stopCallListener()
        unregisterPhoneReceiver()
        CallStateReceiver.eventCallback = null
        super.onDestroy()
    }
}
