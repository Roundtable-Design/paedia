import 'package:paedia/features/memorization/data/memorization_models.dart';

/// Daily memorization reminder preferences.
class MemorizationReminderSettings {
  const MemorizationReminderSettings({
    this.enabled = false,
    this.hour = 8,
    this.minute = 0,
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.secondReminderEnabled = false,
    this.secondHour = 20,
    this.secondMinute = 0,
  });

  factory MemorizationReminderSettings.fromJson(Map<String, dynamic> json) {
    return MemorizationReminderSettings(
      enabled: json['enabled'] as bool? ?? false,
      hour: json['hour'] as int? ?? 8,
      minute: json['minute'] as int? ?? 0,
      weekdays:
          (json['weekdays'] as List<dynamic>?)?.map((e) => e as int).toList() ??
              const [1, 2, 3, 4, 5, 6, 7],
      secondReminderEnabled: json['secondReminderEnabled'] as bool? ?? false,
      secondHour: json['secondHour'] as int? ?? 20,
      secondMinute: json['secondMinute'] as int? ?? 0,
    );
  }

  final bool enabled;
  final int hour;
  final int minute;
  final List<int> weekdays;
  final bool secondReminderEnabled;
  final int secondHour;
  final int secondMinute;

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
        'weekdays': weekdays,
        'secondReminderEnabled': secondReminderEnabled,
        'secondHour': secondHour,
        'secondMinute': secondMinute,
      };

  MemorizationReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    List<int>? weekdays,
    bool? secondReminderEnabled,
    int? secondHour,
    int? secondMinute,
  }) {
    return MemorizationReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      weekdays: weekdays ?? this.weekdays,
      secondReminderEnabled:
          secondReminderEnabled ?? this.secondReminderEnabled,
      secondHour: secondHour ?? this.secondHour,
      secondMinute: secondMinute ?? this.secondMinute,
    );
  }
}

const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
