import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/call_sms_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final CallSmsService _callSms = CallSmsService();
  bool _phonePermission = false;
  bool _smsPermission = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final s = await _callSms.permissionStatus();
    setState(() {
      _phonePermission = s['phone'] ?? false;
      _smsPermission = s['sms'] ?? false;
      _loading = false;
    });
  }

  Future<void> _requestPermissions() async {
    final result = await _callSms.requestPermissions();
    await _checkPermissions();
    if (!mounted) return;
    final ok = (result['phone'] == true) && (result['sms'] == true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'دسترسی‌ها داده شد'
            : 'برخی دسترسی‌ها رد شد. از تنظیمات گوشی فعال کنید.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'تنظیمات',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'دسترسی‌ها',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'برای خواندن وضعیت تماس و ارسال پیامک لازم است.',
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                _permissionTile(
                  title: 'تلفن (READ_PHONE_STATE)',
                  subtitle: 'تشخیص شروع/پایان تماس',
                  granted: _phonePermission,
                  icon: Icons.phone,
                ),
                _permissionTile(
                  title: 'پیامک (SEND_SMS)',
                  subtitle: 'ارسال مستقیم پیامک',
                  granted: _smsPermission,
                  icon: Icons.sms,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _requestPermissions,
                    icon: const Icon(Icons.security),
                    label: const Text('درخواست دسترسی‌ها'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openAppSettings(),
                    icon: const Icon(Icons.settings),
                    label: const Text('تنظیمات سیستم گوشی'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'محدودیت پس‌زمینه (مهم)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB74D)),
                  ),
                  child: const Text(
                    CallSmsService.backgroundLimitationNote,
                    style: TextStyle(fontSize: 13, height: 1.55),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'درباره',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline),
                  title: Text('نسخه'),
                  subtitle: Text('1.0.0'),
                ),
              ],
            ),
    );
  }

  Widget _permissionTile({
    required String title,
    required String subtitle,
    required bool granted,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: granted ? Colors.green : Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
                Text(subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              ],
            ),
          ),
          Icon(
            granted ? Icons.check_circle : Icons.cancel,
            color: granted ? Colors.green : Colors.redAccent,
            size: 22,
          ),
        ],
      ),
    );
  }
}
