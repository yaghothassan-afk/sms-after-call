import 'package:flutter/material.dart';
import '../models/rule.dart';
import '../models/message_template.dart';

class NewRuleScreen extends StatefulWidget {
  final Rule? existing;
  final List<MessageTemplate> templates;

  const NewRuleScreen({
    super.key,
    this.existing,
    required this.templates,
  });

  @override
  State<NewRuleScreen> createState() => _NewRuleScreenState();
}

class _NewRuleScreenState extends State<NewRuleScreen> {
  final _nameController = TextEditingController();
  late List<CallType> _selectedCallTypes;
  bool _everyDay = true;
  bool _allDay = true;
  FrequencyLimit _frequency = FrequencyLimit.everyCall;
  String? _selectedTemplateId;

  final List<String> _weekDayLabels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController.text = e?.name ?? '';
    _selectedCallTypes = List.from(e?.callTypes ?? [CallType.incoming, CallType.missed]);
    _everyDay = e?.everyDay ?? true;
    _allDay = e?.allDay ?? true;
    _frequency = e?.frequency ?? FrequencyLimit.everyCall;
    _selectedTemplateId = e?.templateId ?? (widget.templates.isNotEmpty ? widget.templates.first.id : null);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('نام قانون الزامی است')),
      );
      return;
    }
    if (_selectedTemplateId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('یک الگو انتخاب کنید')),
      );
      return;
    }
    if (_selectedCallTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حداقل یک نوع تماس انتخاب کنید')),
      );
      return;
    }

    final rule = Rule(
      id: widget.existing?.id,
      name: _nameController.text.trim(),
      isEnabled: widget.existing?.isEnabled ?? true,
      callTypes: _selectedCallTypes,
      everyDay: _everyDay,
      allDay: _allDay,
      frequency: _frequency,
      templateId: _selectedTemplateId!,
      excludedNumbers: widget.existing?.excludedNumbers ?? [],
    );

    Navigator.pop(context, rule);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'ویرایش قانون' : 'قانون جدید'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            TextButton(
              onPressed: _save,
              child: const Text('ذخیره', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2196F3))),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // نام قانون
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'نام قانون (الزامی)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),

            // نوع تماس
            const Text('نوع تماس', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 6),
            Text(
              'نوع تماس‌هایی را که این قانون برایشان اجرا می‌شود انتخاب کنید.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                _callTypeChip(CallType.missed, 'از دست رفته'),
                _callTypeChip(CallType.incoming, 'ورودی'),
                _callTypeChip(CallType.outgoing, 'خروجی'),
              ],
            ),
            const SizedBox(height: 24),

            // روزها
            SwitchListTile(
              title: const Text('هر روز'),
              value: _everyDay,
              onChanged: (v) => setState(() => _everyDay = v),
              activeColor: const Color(0xFF2196F3),
              contentPadding: EdgeInsets.zero,
            ),
            if (!_everyDay) ...[
              const SizedBox(height: 8),
              // TODO: انتخاب روزهای هفته
              Text('انتخاب روزهای خاص (به زودی)', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            ],
            const SizedBox(height: 16),

            // ساعت‌ها
            SwitchListTile(
              title: const Text('تمام روز'),
              value: _allDay,
              onChanged: (v) => setState(() => _allDay = v),
              activeColor: const Color(0xFF2196F3),
              contentPadding: EdgeInsets.zero,
            ),
            if (!_allDay) ...[
              const SizedBox(height: 8),
              Text('انتخاب بازه ساعتی (به زودی)', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
            ],
            const SizedBox(height: 24),

            // محدودیت ارسال مجدد
            const Text('محدودیت ارسال مجدد', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 6),
            Text(
              'این قانون هر چند وقت یک‌بار می‌تواند برای یک شماره پیام بفرستد.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            _frequencyTile(FrequencyLimit.everyCall, 'بدون محدودیت (هر بار ارسال شود)'),
            _frequencyTile(FrequencyLimit.oncePerDay, 'روزی یک بار برای هر شماره'),
            _frequencyTile(FrequencyLimit.oncePerWeek, 'هفته‌ای یک بار برای هر شماره'),
            _frequencyTile(FrequencyLimit.onlyOnce, 'فقط یک بار برای هر شماره'),
            const SizedBox(height: 24),

            // انتخاب الگو
            const Text('الگوی پیام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            if (widget.templates.isEmpty)
              const Text('ابتدا یک الگو در بخش الگوها بسازید', style: TextStyle(color: Colors.red))
            else
              ...widget.templates.map((t) => RadioListTile<String>(
                    title: Text(t.name),
                    subtitle: Text(
                      t.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: t.id,
                    groupValue: _selectedTemplateId,
                    onChanged: (v) => setState(() => _selectedTemplateId = v),
                    activeColor: const Color(0xFF2196F3),
                  )),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('ذخیره', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _callTypeChip(CallType type, String label) {
    final selected = _selectedCallTypes.contains(type);
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (v) {
        setState(() {
          if (v) {
            _selectedCallTypes.add(type);
          } else {
            _selectedCallTypes.remove(type);
          }
        });
      },
      selectedColor: const Color(0xFF2196F3),
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _frequencyTile(FrequencyLimit value, String title) {
    return RadioListTile<FrequencyLimit>(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      value: value,
      groupValue: _frequency,
      onChanged: (v) => setState(() => _frequency = v!),
      activeColor: const Color(0xFF2196F3),
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}
