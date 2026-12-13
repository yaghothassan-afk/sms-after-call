import '../models/rule.dart';

/// مدل داخلی تماس اخیر — مستقل از پکیج call log
class RecentCall {
  final String number;
  final String? name;
  final CallType? type;
  final int? timestamp; // ms
  final int? duration; // seconds

  const RecentCall({
    required this.number,
    this.name,
    this.type,
    this.timestamp,
    this.duration,
  });
}
