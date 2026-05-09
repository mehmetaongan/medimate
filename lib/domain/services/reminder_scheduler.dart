import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';

/// Service responsible for generating daily dose occurrences and scheduling notifications.
class ReminderScheduler {
  final AppDatabase _db;
  final NotificationService _notifications;

  ReminderScheduler(this._db, this._notifications);

  /// Generate dose occurrences for a given date based on active reminder rules.
  Future<void> generateDosesForDate(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final existingDoses = await _db.getDosesForDate(date);

    final activeRules = await _db.getAllActiveRules();
    final activeMedicines = await _db.getAllMedicines();
    final activeMedicineIds =
        activeMedicines.where((m) => m.isActive).map((m) => m.id).toSet();

    for (final rule in activeRules) {
      if (!activeMedicineIds.contains(rule.medicineId)) continue;

      // Check start/end date bounds
      final ruleStart = DateTime(
          rule.startDate.year, rule.startDate.month, rule.startDate.day);
      if (startOfDay.isBefore(ruleStart)) continue;
      if (rule.endDate != null) {
        final ruleEnd = DateTime(
            rule.endDate!.year, rule.endDate!.month, rule.endDate!.day);
        if (startOfDay.isAfter(ruleEnd)) continue;
      }

      final scheduleTimes = _getScheduleTimesForRule(rule, date);

      for (final time in scheduleTimes) {
        // Check if this occurrence already exists
        final alreadyExists = existingDoses.any((d) =>
            d.medicineId == rule.medicineId &&
            d.reminderRuleId == rule.id &&
            d.scheduledAt.hour == time.hour &&
            d.scheduledAt.minute == time.minute);

        if (alreadyExists) continue;

        final scheduledAt = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        // Determine initial status
        final now = DateTime.now();
        String status;
        if (scheduledAt.isAfter(now)) {
          status = 'upcoming';
        } else if (now.difference(scheduledAt).inMinutes <= 10) {
          status = 'due';
        } else if (now.difference(scheduledAt).inHours <
            AppConstants.missedGracePeriodHours) {
          status = 'overdue';
        } else {
          status = 'missed';
        }

        final notifId = NotificationService.generateNotificationId(
            rule.medicineId, scheduledAt);

        await _db.insertDose(DoseOccurrencesCompanion.insert(
          medicineId: rule.medicineId,
          reminderRuleId: rule.id,
          scheduledAt: scheduledAt,
          status: Value(status),
          notificationId: Value(notifId),
        ));
      }
    }
  }

  /// Schedule notifications for all upcoming doses today.
  Future<void> scheduleNotificationsForDate(DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    final medicines = await _db.getAllMedicines();
    final medicineMap = {for (final m in medicines) m.id: m};

    for (final dose in doses) {
      if (dose.status != 'upcoming' && dose.status != 'due') continue;
      if (dose.scheduledAt.isBefore(DateTime.now())) continue;

      final medicine = medicineMap[dose.medicineId];
      if (medicine == null) continue;

      final rules = await _db.getRulesForMedicine(medicine.id);
      final rule = rules.isNotEmpty ? rules.first : null;
      final isAlarm = rule?.reminderStyle == 'alarm';
      final persistent =
          rule?.persistentUntilConfirmed ?? true;

      final notifId = dose.notificationId ??
          NotificationService.generateNotificationId(
              medicine.id, dose.scheduledAt);

      await _notifications.scheduleNotification(
        id: notifId,
        title: '💊 Time for ${medicine.name}',
        body: medicine.dosage != null
            ? '${medicine.dosage} — Tap \'I took it\' when done.'
            : 'Tap \'I took it\' when done.',
        scheduledTime: dose.scheduledAt,
        payload: '${dose.id}',
        isAlarm: isAlarm,
        ongoing: persistent,
      );

      // Schedule follow-up reminders
      for (final followUp in AppConstants.reminderFollowUpMinutes) {
        if (followUp == 0) continue;
        final followUpTime =
            dose.scheduledAt.add(Duration(minutes: followUp));
        if (followUpTime.isBefore(DateTime.now())) continue;

        final followUpEmoji = followUp <= 10
            ? '😬'
            : followUp <= 30
                ? '🚨'
                : '😱';

        await _notifications.scheduleNotification(
          id: notifId + followUp,
          title: '$followUpEmoji Still waiting: ${medicine.name}',
          body: 'This dose is still not confirmed.',
          scheduledTime: followUpTime,
          payload: '${dose.id}',
          isAlarm: isAlarm,
        );
      }
    }
  }

  /// Cancel all notifications for a specific dose.
  Future<void> cancelNotificationsForDose(DoseOccurrence dose) async {
    final notifId = dose.notificationId ??
        NotificationService.generateNotificationId(
            dose.medicineId, dose.scheduledAt);
    await _notifications.cancelNotification(notifId);

    // Cancel follow-ups too
    for (final followUp in AppConstants.reminderFollowUpMinutes) {
      if (followUp == 0) continue;
      await _notifications.cancelNotification(notifId + followUp);
    }
  }

  /// Reconcile dose statuses on app open.
  Future<void> reconcileDoseStatuses(DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    final now = DateTime.now();

    for (final dose in doses) {
      if (dose.status == 'taken' || dose.status == 'missed') continue;

      final timeDiff = now.difference(dose.scheduledAt);

      String newStatus;
      if (dose.status == 'snoozed' && dose.snoozedUntil != null) {
        if (now.isBefore(dose.snoozedUntil!)) {
          continue; // Still snoozed
        }
        // Snooze expired
        if (timeDiff.inHours >= AppConstants.missedGracePeriodHours) {
          newStatus = 'missed';
        } else if (timeDiff.inMinutes > 10) {
          newStatus = 'overdue';
        } else {
          newStatus = 'due';
        }
      } else if (timeDiff.inHours >= AppConstants.missedGracePeriodHours) {
        newStatus = 'missed';
      } else if (timeDiff.inMinutes > 10) {
        newStatus = 'overdue';
      } else if (timeDiff.inMinutes >= -1) {
        newStatus = 'due';
      } else {
        newStatus = 'upcoming';
      }

      if (newStatus != dose.status) {
        await _db.updateDoseStatus(dose.id, newStatus);
      }
    }
  }

  /// Get schedule times for a rule on a specific date.
  List<TimeOfDay> _getScheduleTimesForRule(ReminderRule rule, DateTime date) {
    final scheduleType = ScheduleType.values.firstWhere(
      (s) => s.name == rule.scheduleType,
      orElse: () => ScheduleType.fixedTimes,
    );

    switch (scheduleType) {
      case ScheduleType.fixedTimes:
        return MedicineRepository.parseTimesOfDay(rule.timesOfDay);

      case ScheduleType.interval:
        final intervalHours = rule.intervalHours ?? 8;
        final times = MedicineRepository.parseTimesOfDay(rule.timesOfDay);
        final startHour = times.isNotEmpty ? times.first.hour : 8;
        final endHour = times.length > 1 ? times.last.hour : 22;

        final result = <TimeOfDay>[];
        for (int hour = startHour; hour <= endHour; hour += intervalHours) {
          result.add(TimeOfDay(hour: hour, minute: 0));
        }
        return result;

      case ScheduleType.selectedDays:
        final activeDays = MedicineRepository.parseActiveDays(rule.activeDaysOfWeek);
        // date.weekday is 1=Monday, 7=Sunday (ISO 8601)
        if (!activeDays.contains(date.weekday)) return [];
        return MedicineRepository.parseTimesOfDay(rule.timesOfDay);
    }
  }
}

// ── Provider ────────────────────────────────────────────────────────────────

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  final db = ref.watch(databaseProvider);
  final notifs = ref.watch(notificationServiceProvider);
  return ReminderScheduler(db, notifs);
});
