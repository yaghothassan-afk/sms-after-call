import 'package:flutter/material.dart';
import '../models/message_template.dart';
import '../services/call_sms_service.dart';
import '../services/storage_service.dart';

/// پاپ‌آپ انتخاب الگو بعد از تماس (وقتی ارسال خودکار خاموش است)
/// مشابه تصویر چهارم که کاربر فرستاده
class AfterCallDialog extends StatefulWidget {
  final String phoneNumber;
  final String? contactName;

  const AfterCallDialog({
    super.key,
    required this.phoneNumber,
    this.contactName,
  });

  @override
  State<AfterCallDialog> createState() => _AfterCallDialogState();
}

class _AfterCallDialogState extends State<AfterCallDialog> {
  final StorageService _storage = StorageService();
  final CallSmsService _callSms = CallSmsService();
  List<MessageTemplate> _templates = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final list = await _storage.getTemplates();
    setState(() {
      _templates = list;
      _loading = false;
    });
  }

  Future<void> _sendTemplate(MessageTemplate template) async {
    setState(() => _sending = true);

    final result = await _callSms.sendSmsDetailed(
      phoneNumber: widget.phoneNumber,
      message: template.body,
      dedupeExtra: 'manual-${template.id}',
    );

    if (!mounted) return;

    setState(() => _sending = false);

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('«${template.name}» — ${result.message}'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.duplicate ? Colors.orange : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'پیامی را برای ارسال انتخاب کنید',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'به ${widget.phoneNumber}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              if (widget.contactName != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.contactName!,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 20),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_templates.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'هنوز الگویی نساخته‌اید.\nابتدا از بخش الگوها یک الگو بسازید.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _templates.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final t = _templates[index];
                      return Material(
                        color: const Color(0xFFF5F7FA),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _sending ? null : () => _sendTemplate(t),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE3F2FD),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.message,
                                    color: Color(0xFF2196F3),
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        t.body,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_left, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _sending ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('لغو'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// تابع کمکی برای نمایش پاپ‌آپ
Future<bool?> showAfterCallDialog(
  BuildContext context, {
  required String phoneNumber,
  String? contactName,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => AfterCallDialog(
      phoneNumber: phoneNumber,
      contactName: contactName,
    ),
  );
}
