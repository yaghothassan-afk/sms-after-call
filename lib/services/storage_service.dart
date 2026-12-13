import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/message_template.dart';
import '../models/rule.dart';

class StorageService {
  static const String _templatesKey = 'templates';
  static const String _rulesKey = 'rules';
  static const String _autoSendKey = 'auto_send_enabled';

  Future<List<MessageTemplate>> getTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_templatesKey);
    if (jsonString == null) return _defaultTemplates();
    final List list = jsonDecode(jsonString);
    return list.map((e) => MessageTemplate.fromJson(e)).toList();
  }

  Future<void> saveTemplates(List<MessageTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(templates.map((e) => e.toJson()).toList());
    await prefs.setString(_templatesKey, jsonString);
  }

  Future<List<Rule>> getRules() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_rulesKey);
    if (jsonString == null) return [];
    final List list = jsonDecode(jsonString);
    return list.map((e) => Rule.fromJson(e)).toList();
  }

  Future<void> saveRules(List<Rule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(rules.map((e) => e.toJson()).toList());
    await prefs.setString(_rulesKey, jsonString);
  }

  Future<bool> isAutoSendEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoSendKey) ?? false;
  }

  Future<void> setAutoSendEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoSendKey, value);
  }

  List<MessageTemplate> _defaultTemplates() {
    return [
      MessageTemplate(
        name: 'پیامک لینک',
        body:
            'سلام! ممنونم از تماس‌تون! لطفاً برای دیدن موجودی لپ‌تاپ‌ها، آدرس دقیق با مسیریاب، سوابق من و ... این لینک جادویی رو بزنید: zi...',
        usageCount: 1,
      ),
    ];
  }
}
