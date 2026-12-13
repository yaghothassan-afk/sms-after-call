import 'package:flutter/material.dart';
import '../models/rule.dart';
import '../models/message_template.dart';
import '../services/storage_service.dart';
import '../services/call_sms_service.dart';
import '../widgets/after_call_dialog.dart';
import 'new_rule_screen.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  final StorageService _storage = StorageService();
  final CallSmsService _callSms = CallSmsService();
  List<Rule> _rules = [];
  List<MessageTemplate> _templates = [];
  bool _autoSend = false;
  bool _loading = true;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final rules = await _storage.getRules();
    final templates = await _storage.getTemplates();
    final auto = await _storage.isAutoSendEnabled();
    setState(() {
      _rules = rules;
      _templates = templates;
      _autoSend = auto;
      _loading = false;
    });
  }

  Future<void> _toggleAutoSend(bool value) async {
    await _storage.setAutoSendEnabled(value);
    setState(() => _autoSend = value);
    if (value) {
      // وقتی روشن شد، یکبار پردازش کن
      _processLastCalls();
    }
  }

  Future<void> _processLastCalls() async {
    setState(() => _processing = true);

    final hasPerm = await _callSms.hasRequiredPermissions();
    if (!hasPerm) {
      final grantedMap = await _callSms.requestPermissions();
      final granted = (grantedMap['phone'] == true) && (grantedMap['sms'] == true);
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لطفاً دسترسی تلفن و پیامک را بدهید')),
          );
        }
        setState(() => _processing = false);
        return;
      }
    }

    if (_autoSend) {
      // حالت خودکار
      final results = await _callSms.processAutoSend();
      if (mounted) {
        if (results.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تماس جدیدی برای پردازش وجود نداشت')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(results.join('\n'))),
          );
        }
      }
    } else {
      // حالت دستی: پاپ‌آپ انتخاب الگو
      final lastCall = await _callSms.getLastCall();
      if (lastCall == null || lastCall.number.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تماس اخیری پیدا نشد')),
          );
        }
      } else {
        if (mounted) {
          await showAfterCallDialog(
            context,
            phoneNumber: lastCall.number,
            contactName: lastCall.name,
          );
        }
      }
    }

    setState(() => _processing = false);
  }

  Future<void> _openNewRule({Rule? edit}) async {
    final result = await Navigator.push<Rule>(
      context,
      MaterialPageRoute(
        builder: (_) => NewRuleScreen(
          existing: edit,
          templates: _templates,
        ),
      ),
    );
    if (result != null) {
      if (edit != null) {
        final index = _rules.indexWhere((r) => r.id == edit.id);
        if (index != -1) _rules[index] = result;
      } else {
        _rules.insert(0, result);
      }
      await _storage.saveRules(_rules);
      setState(() {});
    }
  }

  Future<void> _toggleRule(Rule rule, bool value) async {
    final updated = rule.copyWith(isEnabled: value);
    final index = _rules.indexWhere((r) => r.id == rule.id);
    if (index != -1) {
      _rules[index] = updated;
      await _storage.saveRules(_rules);
      setState(() {});
    }
  }

  Future<void> _deleteRule(Rule rule) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف قانون'),
        content: Text('آیا از حذف قانون «${rule.name}» مطمئن هستید؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      _rules.removeWhere((r) => r.id == rule.id);
      await _storage.saveRules(_rules);
      setState(() {});
    }
  }

  String _getTemplateName(String id) {
    return _templates
        .firstWhere((t) => t.id == id, orElse: () => MessageTemplate(name: 'نامشخص', body: ''))
        .name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'قانون‌های ارسال',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                // کارت ارسال خودکار
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ارسال خودکار',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'وقتی تماسی تمام شود، پیام طبق قانون‌های شما خودکار فرستاده می‌شود.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _autoSend,
                        onChanged: _toggleAutoSend,
                        activeColor: Colors.white,
                        activeTrackColor: Colors.white.withOpacity(0.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // دکمه پردازش آخرین تماس (اتصال واقعی)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _processing ? null : _processLastCalls,
                    icon: _processing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.phone_callback),
                    label: Text(
                      _autoSend
                          ? 'پردازش خودکار تماس‌های اخیر'
                          : 'ارسال پیامک برای آخرین تماس',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _autoSend
                      ? 'با این دکمه تماس‌های اخیر طبق قوانین ارسال می‌شوند.'
                      : 'با این دکمه پاپ‌آپ انتخاب الگو برای آخرین تماس‌گیرنده باز می‌شود.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                const Text(
                  'قانون‌ها',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                if (_rules.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        'هنوز قانونی نساخته‌اید.\nبا دکمه + قانون جدید بسازید.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ),
                  )
                else
                  ..._rules.map((rule) => _RuleCard(
                        rule: rule,
                        templateName: _getTemplateName(rule.templateId),
                        onToggle: (v) => _toggleRule(rule, v),
                        onEdit: () => _openNewRule(edit: rule),
                        onDelete: () => _deleteRule(rule),
                      )),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openNewRule(),
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final Rule rule;
  final String templateName;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RuleCard({
    required this.rule,
    required this.templateName,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Switch(
                value: rule.isEnabled,
                onChanged: onToggle,
                activeColor: const Color(0xFF2196F3),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rule.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: rule.isEnabled ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ...rule.callTypes.map((t) {
                String label;
                switch (t) {
                  case CallType.incoming:
                    label = 'ورودی';
                    break;
                  case CallType.missed:
                    label = 'از دست رفته';
                    break;
                  case CallType.outgoing:
                    label = 'خروجی';
                    break;
                }
                return _chip(label);
              }),
              if (rule.everyDay) _chip('هر روز'),
              if (rule.allDay) _chip('تمام روز'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.message, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  templateName,
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: Color(0xFF1976D2)),
      ),
    );
  }
}
