import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/templates_screen.dart';
import 'screens/rules_screen.dart';
import 'screens/scheduled_screen.dart';
import 'screens/settings_screen.dart';
import 'services/call_sms_service.dart';
import 'services/storage_service.dart';
import 'widgets/after_call_dialog.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SmsAfterCallApp());
}

class SmsAfterCallApp extends StatelessWidget {
  const SmsAfterCallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ارسال پیامک بعد از تماس',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [
        Locale('fa', 'IR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2196F3),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final CallSmsService _callSms = CallSmsService();
  final StorageService _storage = StorageService();

  final List<Widget> _screens = const [
    TemplatesScreen(),
    RulesScreen(),
    ScheduledScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCallListener();
  }

  Future<void> _initCallListener() async {
    // درخواست دسترسی در صورت نیاز
    final hasPerm = await _callSms.hasRequiredPermissions();
    if (!hasPerm) {
      await _callSms.requestPermissions();
    }

    // شروع گوش دادن به پایان تماس
    _callSms.startListeningForCallEnd(onEnded: (number) async {
      final autoEnabled = await _storage.isAutoSendEnabled();

      if (autoEnabled) {
        // حالت خودکار: سرویس خودش پیام را می‌فرستد
        await _callSms.handleCallEnded(number);
      } else {
        // حالت دستی: پاپ‌آپ انتخاب الگو را نشان بده
        if (mounted && number.isNotEmpty) {
          await showAfterCallDialog(
            context,
            phoneNumber: number,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _callSms.stopListeningForCallEnd();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // وقتی اپ دوباره فعال می‌شود، لیسنر را دوباره چک کن
    if (state == AppLifecycleState.resumed) {
      _callSms.startListeningForCallEnd(onEnded: (number) async {
        final autoEnabled = await _storage.isAutoSendEnabled();
        if (autoEnabled) {
          await _callSms.handleCallEnded(number);
        } else if (mounted && number.isNotEmpty) {
          await showAfterCallDialog(context, phoneNumber: number);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(0, Icons.description_outlined, Icons.description, 'الگوها'),
                  _buildNavItem(1, Icons.rule_outlined, Icons.rule, 'قانون‌ها'),
                  _buildNavItem(2, Icons.schedule_outlined, Icons.schedule, 'زمان‌بندی‌شده'),
                  _buildNavItem(3, Icons.settings_outlined, Icons.settings, 'تنظیمات'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? const Color(0xFF2196F3) : Colors.grey[600],
              size: 26,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? const Color(0xFF2196F3) : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
