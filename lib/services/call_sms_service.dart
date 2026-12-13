import 'dart:async';
import 'package:call_log/call_log.dart' as call_log;
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/message_template.dart';
import '../models/rule.dart';
import 'storage_service.dart';

class CallSmsService {
  final StorageService _storage = StorageService();

  static const String _lastProcessedKey = 'last_processed_call_timestamp';
  static const String _sentKeysKey = 'sent_sms_keys'; // جلوگیری از تکرار
  static const MethodChannel _smsChannel =
      MethodChannel('com.example.sms_after_call/sms');
  static const EventChannel _callEventChannel =
      EventChannel('com.example.sms_after_call/call_events');

  StreamSubscription? _callSubscription;
  Function(String number)? onCallEnded;

  /// متن محدودیت پس‌زمینه (صریح)
  static const String backgroundLimitationNote =
      'تشخیص پایان تماس وقتی اپ Force Stop شده یا توسط سیستم اندروید از حافظه خارج شده باشد '
      'تضمین نمی‌شود. روی Android 10 به بعد محدودیت‌های پس‌زمینه شدید است. '
      'بهترین حالت: اپ در پس‌زمینه باز بماند یا بلافاصله بعد از تماس باز شود. '
      'این قابلیت «قطعی در همه شرایط» نیست.';

  void startListeningForCallEnd({Function(String number)? onEnded}) {
    onCallEnded = onEnded;
    _callSubscription?.cancel();
    _callSubscription = _callEventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Map) {
          final eventType = event['event'];
          final number = event['number']?.toString() ?? '';
          if (eventType == 'call_ended' && number.isNotEmpty) {
            onCallEnded?.call(number);
          }
        }
      },
      onError: (e) {
        // ignore: avoid_print
        print('call event error: $e');
      },
    );
    _smsChannel.invokeMethod('startCallListener').catchError((_) {});
  }

  void stopListeningForCallEnd() {
    _callSubscription?.cancel();
    _callSubscription = null;
    _smsChannel.invokeMethod('stopCallListener').catchError((_) {});
  }

  Future<String> getNativeBackgroundNote() async {
    try {
      final n = await _smsChannel.invokeMethod<String>('getBackgroundLimitationNote');
      return n ?? backgroundLimitationNote;
    } catch (_) {
      return backgroundLimitationNote;
    }
  }

  Future<Map<String, bool>> requestPermissions() async {
    final statuses = await [
      Permission.phone,
      Permission.sms,
    ].request();

    // READ_CALL_LOG در بعضی نسخه‌ها جدا است
    try {
      await Permission.phone.request();
    } catch (_) {}

    return {
      'phone': statuses[Permission.phone]?.isGranted ?? false,
      'sms': statuses[Permission.sms]?.isGranted ?? false,
    };
  }

  Future<bool> hasRequiredPermissions() async {
    final phone = await Permission.phone.status;
    final sms = await Permission.sms.status;
    return phone.isGranted && sms.isGranted;
  }

  Future<Map<String, bool>> permissionStatus() async {
    return {
      'phone': (await Permission.phone.status).isGranted,
      'sms': (await Permission.sms.status).isGranted,
    };
  }

  Future<List<call_log.CallLogEntry>> getRecentRelevantCalls({int limit = 10}) async {
    try {
      final now = DateTime.now();
      final from = now.subtract(const Duration(days: 2)).millisecondsSinceEpoch;
      final entries = await call_log.CallLog.query(
        dateFrom: from,
        dateTo: now.millisecondsSinceEpoch,
      );
      final relevant = entries.where((e) {
        return e.callType == call_log.CallType.incoming ||
            e.callType == call_log.CallType.missed ||
            e.callType == call_log.CallType.outgoing;
      }).toList();
      relevant.sort((a, b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0));
      return relevant.take(limit).toList();
    } catch (e) {
      // ignore: avoid_print
      print('call log error: $e');
      return [];
    }
  }

  Future<call_log.CallLogEntry?> getLastCall() async {
    final calls = await getRecentRelevantCalls(limit: 1);
    return calls.isNotEmpty ? calls.first : null;
  }

  String normalizeNumber(String phoneNumber) {
    String number = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    if (number.startsWith('0') && number.length == 11) {
      number = '+98${number.substring(1)}';
    } else if (number.startsWith('98') && !number.startsWith('+') && number.length >= 12) {
      number = '+$number';
    }
    return number;
  }

  /// کلید یکتا برای جلوگیری از ارسال تکراری (شماره + روز + نوع)
  String _dedupeKey(String number, {String? extra}) {
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final n = normalizeNumber(number).replaceAll(RegExp(r'[^\d]'), '');
    return '$n|$day|${extra ?? ""}';
  }

  Future<bool> wasAlreadySent(String number, {String? extra}) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getStringList(_sentKeysKey) ?? [];
    return keys.contains(_dedupeKey(number, extra: extra));
  }

  Future<void> markAsSent(String number, {String? extra}) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getStringList(_sentKeysKey) ?? [];
    final key = _dedupeKey(number, extra: extra);
    if (!keys.contains(key)) {
      keys.add(key);
      // نگه داشتن حداکثر ۲۰۰ کلید اخیر
      while (keys.length > 200) {
        keys.removeAt(0);
      }
      await prefs.setStringList(_sentKeysKey, keys);
    }
  }

  Future<bool> isAlreadyProcessed(int? timestamp) async {
    if (timestamp == null) return true;
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_lastProcessedKey) ?? 0;
    return timestamp <= last;
  }

  Future<void> markAsProcessed(int? timestamp) async {
    if (timestamp == null) return;
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_lastProcessedKey) ?? 0;
    if (timestamp > last) {
      await prefs.setInt(_lastProcessedKey, timestamp);
    }
  }

  Future<bool> _sendDirectSms(String number, String message) async {
    try {
      final result = await _smsChannel.invokeMethod<bool>('sendDirectSms', {
        'number': number,
        'message': message,
      });
      return result == true;
    } on PlatformException catch (e) {
      // ignore: avoid_print
      print('direct sms PlatformException: ${e.code} ${e.message}');
      return false;
    } catch (e) {
      // ignore: avoid_print
      print('direct sms error: $e');
      return false;
    }
  }

  Future<bool> _sendViaSmsApp(String number, String message) async {
    try {
      final uri = Uri(
        scheme: 'sms',
        path: number,
        queryParameters: {'body': message},
      );
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
      return false;
    } catch (e) {
      // ignore: avoid_print
      print('sms app error: $e');
      return false;
    }
  }

  /// نتیجه ارسال با جزئیات خطا
  Future<SmsSendResult> sendSmsDetailed({
    required String phoneNumber,
    required String message,
    bool preferDirect = true,
    bool skipIfDuplicate = true,
    String? dedupeExtra,
  }) async {
    final number = normalizeNumber(phoneNumber);
    if (number.isEmpty) {
      return SmsSendResult(false, 'شماره نامعتبر است');
    }
    if (message.trim().isEmpty) {
      return SmsSendResult(false, 'متن پیام خالی است');
    }

    if (skipIfDuplicate && await wasAlreadySent(number, extra: dedupeExtra)) {
      return SmsSendResult(false, 'قبلاً برای این شماره امروز ارسال شده (جلوگیری از تکرار)', duplicate: true);
    }

    if (preferDirect) {
      final ok = await _sendDirectSms(number, message);
      if (ok) {
        await markAsSent(number, extra: dedupeExtra);
        return SmsSendResult(true, 'ارسال مستقیم موفق');
      }
    }

    final viaApp = await _sendViaSmsApp(number, message);
    if (viaApp) {
      await markAsSent(number, extra: dedupeExtra);
      return SmsSendResult(true, 'اپ پیامک سیستم باز شد');
    }
    return SmsSendResult(false, 'ارسال ناموفق — مجوز SMS یا محدودیت سیستم را بررسی کنید');
  }

  Future<bool> sendSms({
    required String phoneNumber,
    required String message,
    bool preferDirect = true,
  }) async {
    final r = await sendSmsDetailed(
      phoneNumber: phoneNumber,
      message: message,
      preferDirect: preferDirect,
    );
    return r.success;
  }

  CallType? _mapCallType(call_log.CallType? type) {
    switch (type) {
      case call_log.CallType.incoming:
        return CallType.incoming;
      case call_log.CallType.missed:
        return CallType.missed;
      case call_log.CallType.outgoing:
        return CallType.outgoing;
      default:
        return null;
    }
  }

  Future<Rule?> findMatchingRule(call_log.CallLogEntry call) async {
    final rules = await _storage.getRules();
    final enabledRules = rules.where((r) => r.isEnabled).toList();
    if (enabledRules.isEmpty) return null;

    final ourType = _mapCallType(call.callType);
    if (ourType == null) return null;

    for (final rule in enabledRules) {
      if (!rule.callTypes.contains(ourType)) continue;
      final number = call.number ?? '';
      if (rule.excludedNumbers.any((ex) => number.contains(ex))) continue;
      return rule;
    }
    return null;
  }

  Future<void> handleCallEnded(String number) async {
    final autoEnabled = await _storage.isAutoSendEnabled();
    if (!autoEnabled) return;

    if (await wasAlreadySent(number, extra: 'auto')) return;

    final calls = await getRecentRelevantCalls(limit: 5);
    call_log.CallLogEntry? matched;
    final digits = number.replaceAll(RegExp(r'[^\d]'), '');
    for (final c in calls) {
      final cn = (c.number ?? '').replaceAll(RegExp(r'[^\d]'), '');
      if (cn.isNotEmpty && (cn.contains(digits) || digits.contains(cn))) {
        matched = c;
        break;
      }
    }

    if (matched != null) {
      if (await isAlreadyProcessed(matched.timestamp)) return;
      final rule = await findMatchingRule(matched);
      if (rule == null) {
        await markAsProcessed(matched.timestamp);
        return;
      }
      final templates = await _storage.getTemplates();
      MessageTemplate? template;
      try {
        template = templates.firstWhere((t) => t.id == rule.templateId);
      } catch (_) {}
      if (template == null || template.body.isEmpty) {
        await markAsProcessed(matched.timestamp);
        return;
      }
      await sendSmsDetailed(
        phoneNumber: number,
        message: template.body,
        dedupeExtra: 'auto-${rule.id}',
      );
      await markAsProcessed(matched.timestamp);
    } else {
      // بدون لاگ تماس؛ فقط اگر الگو/قانون عمومی باشد نمی‌فرستیم مگر دکمه دستی
    }
  }

  Future<List<String>> processAutoSend() async {
    final autoEnabled = await _storage.isAutoSendEnabled();
    if (!autoEnabled) return [];

    if (!await hasRequiredPermissions()) {
      return ['دسترسی‌های تلفن/پیامک داده نشده است'];
    }

    final calls = await getRecentRelevantCalls(limit: 5);
    final results = <String>[];

    for (final call in calls) {
      if (await isAlreadyProcessed(call.timestamp)) continue;
      final rule = await findMatchingRule(call);
      if (rule == null) {
        await markAsProcessed(call.timestamp);
        continue;
      }
      final templates = await _storage.getTemplates();
      MessageTemplate? template;
      try {
        template = templates.firstWhere((t) => t.id == rule.templateId);
      } catch (_) {}
      if (template == null || template.body.isEmpty) {
        await markAsProcessed(call.timestamp);
        continue;
      }
      final number = call.number ?? '';
      if (number.isEmpty) {
        await markAsProcessed(call.timestamp);
        continue;
      }
      final r = await sendSmsDetailed(
        phoneNumber: number,
        message: template.body,
        dedupeExtra: 'batch-${rule.id}',
      );
      results.add(r.success
          ? 'ارسال به $number — ${r.message}'
          : 'ناموفق $number — ${r.message}');
      await markAsProcessed(call.timestamp);
    }
    return results;
  }
}

class SmsSendResult {
  final bool success;
  final String message;
  final bool duplicate;
  SmsSendResult(this.success, this.message, {this.duplicate = false});
}
