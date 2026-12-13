import 'package:uuid/uuid.dart';

enum CallType { incoming, missed, outgoing }

enum FrequencyLimit {
  everyCall,      // بعد از هر تماس
  oncePerDay,     // روزی یک بار
  oncePerWeek,    // هفته‌ای یک بار
  onlyOnce,       // فقط یک بار
  custom,         // فاصله دلخواه
}

class Rule {
  final String id;
  final String name;
  final bool isEnabled;
  final List<CallType> callTypes;
  final bool everyDay;
  final List<int> weekDays; // 1=شنبه ... 7=جمعه (یا استاندارد DateTime)
  final bool allDay;
  final String? startTime; // "09:00"
  final String? endTime;   // "18:00"
  final FrequencyLimit frequency;
  final int? customDays;   // برای فاصله دلخواه
  final String templateId;
  final List<String> excludedNumbers; // شماره‌های مستثنی

  Rule({
    String? id,
    required this.name,
    this.isEnabled = true,
    this.callTypes = const [CallType.incoming, CallType.missed],
    this.everyDay = true,
    this.weekDays = const [1, 2, 3, 4, 5, 6, 7],
    this.allDay = true,
    this.startTime,
    this.endTime,
    this.frequency = FrequencyLimit.everyCall,
    this.customDays,
    required this.templateId,
    this.excludedNumbers = const [],
  }) : id = id ?? const Uuid().v4();

  Rule copyWith({
    String? name,
    bool? isEnabled,
    List<CallType>? callTypes,
    bool? everyDay,
    List<int>? weekDays,
    bool? allDay,
    String? startTime,
    String? endTime,
    FrequencyLimit? frequency,
    int? customDays,
    String? templateId,
    List<String>? excludedNumbers,
  }) {
    return Rule(
      id: id,
      name: name ?? this.name,
      isEnabled: isEnabled ?? this.isEnabled,
      callTypes: callTypes ?? this.callTypes,
      everyDay: everyDay ?? this.everyDay,
      weekDays: weekDays ?? this.weekDays,
      allDay: allDay ?? this.allDay,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      frequency: frequency ?? this.frequency,
      customDays: customDays ?? this.customDays,
      templateId: templateId ?? this.templateId,
      excludedNumbers: excludedNumbers ?? this.excludedNumbers,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isEnabled': isEnabled,
        'callTypes': callTypes.map((e) => e.name).toList(),
        'everyDay': everyDay,
        'weekDays': weekDays,
        'allDay': allDay,
        'startTime': startTime,
        'endTime': endTime,
        'frequency': frequency.name,
        'customDays': customDays,
        'templateId': templateId,
        'excludedNumbers': excludedNumbers,
      };

  factory Rule.fromJson(Map<String, dynamic> json) {
    return Rule(
      id: json['id'],
      name: json['name'],
      isEnabled: json['isEnabled'] ?? true,
      callTypes: (json['callTypes'] as List<dynamic>?)
              ?.map((e) => CallType.values.firstWhere((c) => c.name == e))
              .toList() ??
          [CallType.incoming, CallType.missed],
      everyDay: json['everyDay'] ?? true,
      weekDays: List<int>.from(json['weekDays'] ?? [1, 2, 3, 4, 5, 6, 7]),
      allDay: json['allDay'] ?? true,
      startTime: json['startTime'],
      endTime: json['endTime'],
      frequency: FrequencyLimit.values.firstWhere(
        (e) => e.name == json['frequency'],
        orElse: () => FrequencyLimit.everyCall,
      ),
      customDays: json['customDays'],
      templateId: json['templateId'],
      excludedNumbers: List<String>.from(json['excludedNumbers'] ?? []),
    );
  }
}
