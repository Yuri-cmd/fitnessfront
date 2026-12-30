class NotificationSettings {
  final bool workoutEnabled;
  final String workoutTime;
  final bool waterEnabled;
  final List<String> waterTimes;
  final int waterGoalGlasses;
  final bool morningEnabled;
  final String morningTime;
  final bool eveningEnabled;
  final String eveningTime;
  final bool birthdayEnabled;

  /// Días ISO (1 = lunes). Vacío = todos los días.
  final List<int> trainingDays;
  final bool weighInEnabled;
  final String weighInTime;
  final bool mealEnabled;
  final String mealTime;
  final bool weeklyReportEnabled;
  final bool checkinEnabled;

  const NotificationSettings({
    required this.workoutEnabled,
    required this.workoutTime,
    required this.waterEnabled,
    required this.waterTimes,
    required this.waterGoalGlasses,
    required this.morningEnabled,
    required this.morningTime,
    required this.eveningEnabled,
    required this.eveningTime,
    required this.birthdayEnabled,
    required this.trainingDays,
    required this.weighInEnabled,
    required this.weighInTime,
    required this.mealEnabled,
    required this.mealTime,
    required this.weeklyReportEnabled,
    required this.checkinEnabled,
  });

  factory NotificationSettings.fromJson(Map<String, dynamic> json) =>
      NotificationSettings(
        workoutEnabled: json['workout_reminder_enabled'] as bool,
        workoutTime: json['workout_reminder_time'] as String,
        waterEnabled: json['water_reminder_enabled'] as bool,
        waterTimes: List<String>.from(
            (json['water_reminder_times'] as List).cast<String>()),
        waterGoalGlasses: (json['water_goal_glasses'] as num).toInt(),
        morningEnabled:
            json['morning_motivation_enabled'] as bool? ?? true,
        morningTime:
            json['morning_motivation_time'] as String? ?? '07:00',
        eveningEnabled:
            json['evening_motivation_enabled'] as bool? ?? true,
        eveningTime:
            json['evening_motivation_time'] as String? ?? '21:00',
        birthdayEnabled:
            json['birthday_notification_enabled'] as bool? ?? true,
        trainingDays: (json['training_days'] as List<dynamic>? ?? [])
            .map((d) => (d as num).toInt())
            .toList(),
        weighInEnabled: json['weigh_in_reminder_enabled'] as bool? ?? true,
        weighInTime: json['weigh_in_reminder_time'] as String? ?? '07:30',
        mealEnabled: json['meal_reminder_enabled'] as bool? ?? true,
        mealTime: json['meal_reminder_time'] as String? ?? '14:30',
        weeklyReportEnabled: json['weekly_report_enabled'] as bool? ?? true,
        checkinEnabled: json['checkin_reminder_enabled'] as bool? ?? true,
      );
}
