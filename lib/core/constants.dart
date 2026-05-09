/// Core constants used throughout the MediMate app.
class AppConstants {
  AppConstants._();

  // App metadata
  static const String appName = 'MediMate';
  static const String appTagline = 'Your friendly daily medication buddy.';
  static const String appVersion = '1.0.0';

  // Disclaimer
  static const String disclaimer =
      'This app is a personal reminder tool and does not replace medical advice. '
      'For critical medication schedules, also follow your doctor\'s instructions.';

  // Privacy note
  static const String privacyNote =
      'Private by design. Your medication data stays on this device.';

  // Shared Preferences keys
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyDefaultReminderStyle = 'default_reminder_style';
  static const String keyDefaultSnoozeDuration = 'default_snooze_duration';
  static const String keyUrgencyEmojisEnabled = 'urgency_emojis_enabled';
  static const String keyPersistentReminders = 'persistent_reminders';

  // Default values
  static const int defaultSnoozeDurationMinutes = 10;
  static const int maxSnoozeMinutes = 60;

  // Reminder follow-up intervals (minutes after due time)
  static const List<int> reminderFollowUpMinutes = [0, 10, 30, 60];

  // Grace period before marking as missed (hours)
  static const int missedGracePeriodHours = 4;

  // Available medicine emojis
  static const List<String> medicineEmojis = [
    '💊', '🧪', '🌿', '❤️', '🧠', '💤', '☀️', '💧',
    '🦴', '👁️', '🫁', '🩹', '🧬', '🍀', '⭐', '🎯',
  ];

  // Available medicine colors
  static const List<int> medicineColors = [
    0xFF2E7D6F, // Teal green
    0xFF5C6BC0, // Indigo
    0xFFE57373, // Red
    0xFFFFB74D, // Amber
    0xFF81C784, // Green
    0xFF64B5F6, // Blue
    0xFFBA68C8, // Purple
    0xFFFF8A65, // Deep orange
    0xFF4DD0E1, // Cyan
    0xFFA1887F, // Brown
    0xFF90A4AE, // Blue grey
    0xFFF06292, // Pink
  ];

  // Urgency emojis based on time difference
  static String getUrgencyEmoji(Duration timeDifference) {
    final minutes = timeDifference.inMinutes;
    if (minutes > 60) return '😊';
    if (minutes > 15) return '⏰🙂';
    if (minutes >= -10) return '💊🔔';
    if (minutes >= -30) return '😬💊';
    if (minutes >= -60) return '😟🚨';
    return '😱🆘';
  }

  // Status emojis
  static const String emojiTaken = '✅🎉';
  static const String emojiPerfectDay = '🌟🔥';
  static const String emojiStreak = '🔥';
  static const String emojiCelebrate = '🎉';

  // Microcopy
  static const List<String> streakMessages = [
    'You\'re building a great habit 🌱',
    'Keep it up! 💪',
    'Consistency is key 🗝️',
    'Your health thanks you ❤️',
    'Amazing dedication! 🌟',
  ];

  static const List<String> perfectDayMessages = [
    'Perfect day! 🌟',
    'All doses taken! 🎉',
    'Flawless! 💯',
    'You nailed it today! 🏆',
  ];

  static const List<String> encouragementMessages = [
    'A small step for today, a big win for your health 🌱',
    'You\'re doing great! 💪',
    'Every dose counts ✨',
    'Taking care of yourself is important 💚',
  ];

  // Days of week
  static const List<String> dayNames = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ];

  static const List<String> dayAbbreviations = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];
}

/// Schedule type for a reminder rule.
enum ScheduleType {
  fixedTimes,
  interval,
  selectedDays;

  String get displayName {
    switch (this) {
      case ScheduleType.fixedTimes:
        return 'Specific times';
      case ScheduleType.interval:
        return 'Every X hours';
      case ScheduleType.selectedDays:
        return 'Selected days';
    }
  }
}

/// Reminder notification style.
enum ReminderStyle {
  gentle,
  normal,
  alarm;

  String get displayName {
    switch (this) {
      case ReminderStyle.gentle:
        return 'Gentle';
      case ReminderStyle.normal:
        return 'Normal';
      case ReminderStyle.alarm:
        return 'Alarm-like';
    }
  }

  String get description {
    switch (this) {
      case ReminderStyle.gentle:
        return 'Quiet notification';
      case ReminderStyle.normal:
        return 'Standard notification with sound';
      case ReminderStyle.alarm:
        return 'More noticeable, alarm-like alert';
    }
  }
}

/// Status of a dose occurrence.
enum DoseStatus {
  upcoming,
  due,
  taken,
  overdue,
  missed,
  snoozed;

  String get displayName {
    switch (this) {
      case DoseStatus.upcoming:
        return 'Upcoming';
      case DoseStatus.due:
        return 'Due now';
      case DoseStatus.taken:
        return 'Taken';
      case DoseStatus.overdue:
        return 'Overdue';
      case DoseStatus.missed:
        return 'Missed';
      case DoseStatus.snoozed:
        return 'Snoozed';
    }
  }

  String get emoji {
    switch (this) {
      case DoseStatus.upcoming:
        return '😊';
      case DoseStatus.due:
        return '💊🔔';
      case DoseStatus.taken:
        return '✅';
      case DoseStatus.overdue:
        return '😬';
      case DoseStatus.missed:
        return '❌';
      case DoseStatus.snoozed:
        return '💤';
    }
  }

  bool get isActive =>
      this == DoseStatus.upcoming ||
      this == DoseStatus.due ||
      this == DoseStatus.overdue ||
      this == DoseStatus.snoozed;
}
