import 'package:uuid/uuid.dart';

class MessageTemplate {
  final String id;
  final String name;
  final String? subject;
  final String body;
  final DateTime createdAt;
  final int usageCount;

  MessageTemplate({
    String? id,
    required this.name,
    this.subject,
    required this.body,
    DateTime? createdAt,
    this.usageCount = 0,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  MessageTemplate copyWith({
    String? name,
    String? subject,
    String? body,
    int? usageCount,
  }) {
    return MessageTemplate(
      id: id,
      name: name ?? this.name,
      subject: subject ?? this.subject,
      body: body ?? this.body,
      createdAt: createdAt,
      usageCount: usageCount ?? this.usageCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subject': subject,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'usageCount': usageCount,
      };

  factory MessageTemplate.fromJson(Map<String, dynamic> json) {
    return MessageTemplate(
      id: json['id'],
      name: json['name'],
      subject: json['subject'],
      body: json['body'],
      createdAt: DateTime.parse(json['createdAt']),
      usageCount: json['usageCount'] ?? 0,
    );
  }
}
