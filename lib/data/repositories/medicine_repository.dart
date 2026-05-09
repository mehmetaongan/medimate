import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import '../../core/constants.dart';

/// Repository for medicine-related data operations.
class MedicineRepository {
  final AppDatabase _db;

  MedicineRepository(this._db);

  Stream<List<Medicine>> watchAllMedicines() => _db.watchAllMedicines();
  Stream<List<Medicine>> watchActiveMedicines() => _db.watchActiveMedicines();

  Future<Medicine> getMedicineById(int id) => _db.getMedicineById(id);

  Future<int> addMedicine({
    required String name,
    String? dosage,
    String? instructions,
    String emoji = '💊',
    int color = 0xFF2E7D6F,
  }) {
    return _db.insertMedicine(MedicinesCompanion.insert(
      name: name,
      dosage: Value(dosage),
      instructions: Value(instructions),
      emoji: Value(emoji),
      color: Value(color),
    ));
  }

  Future<void> updateMedicine({
    required int id,
    required String name,
    String? dosage,
    String? instructions,
    String emoji = '💊',
    int color = 0xFF2E7D6F,
    bool isActive = true,
  }) {
    return _db.updateMedicine(MedicinesCompanion(
      id: Value(id),
      name: Value(name),
      dosage: Value(dosage),
      instructions: Value(instructions),
      emoji: Value(emoji),
      color: Value(color),
      isActive: Value(isActive),
      updatedAt: Value(DateTime.now()),
    )).then((_) {});
  }

  Future<void> deleteMedicine(int id) async {
    await _db.deleteDosesForMedicine(id);
    await _db.deleteRulesForMedicine(id);
    await _db.deleteMedicine(id);
  }

  Future<void> toggleMedicineActive(int id, bool isActive) {
    return _db.updateMedicine(MedicinesCompanion(
      id: Value(id),
      isActive: Value(isActive),
      updatedAt: Value(DateTime.now()),
    )).then((_) {});
  }

  // ── Reminder Rules ────────────────────────────────────────────────────

  Future<List<ReminderRule>> getRulesForMedicine(int medicineId) {
    return _db.getRulesForMedicine(medicineId);
  }

  Stream<List<ReminderRule>> watchRulesForMedicine(int medicineId) {
    return _db.watchRulesForMedicine(medicineId);
  }

  Future<int> addReminderRule({
    required int medicineId,
    required ScheduleType scheduleType,
    List<TimeOfDay> timesOfDay = const [],
    int? intervalHours,
    List<int> activeDaysOfWeek = const [],
    required DateTime startDate,
    DateTime? endDate,
    ReminderStyle reminderStyle = ReminderStyle.normal,
    bool persistentUntilConfirmed = true,
    bool urgencyEmojisEnabled = true,
  }) {
    final timesJson = jsonEncode(
      timesOfDay.map((t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}').toList(),
    );
    final daysJson = jsonEncode(activeDaysOfWeek);

    return _db.insertRule(ReminderRulesCompanion.insert(
      medicineId: medicineId,
      scheduleType: scheduleType.name,
      timesOfDay: Value(timesJson),
      intervalHours: Value(intervalHours),
      activeDaysOfWeek: Value(daysJson),
      startDate: Value(startDate),
      endDate: Value(endDate),
      reminderStyle: Value(reminderStyle.name),
      persistentUntilConfirmed: Value(persistentUntilConfirmed),
      urgencyEmojisEnabled: Value(urgencyEmojisEnabled),
    ));
  }

  Future<void> deleteRulesForMedicine(int medicineId) {
    return _db.deleteRulesForMedicine(medicineId).then((_) {});
  }

  // ── Dose Occurrences ──────────────────────────────────────────────────

  Stream<List<DoseOccurrence>> watchDosesForDate(DateTime date) {
    return _db.watchDosesForDate(date);
  }

  Future<List<DoseOccurrence>> getDosesForDate(DateTime date) {
    return _db.getDosesForDate(date);
  }

  Future<void> markDoseTaken(int doseId) => _db.markDoseTaken(doseId);

  Future<void> snoozeDose(int doseId, int snoozeMinutes) {
    final snoozedUntil = DateTime.now().add(Duration(minutes: snoozeMinutes));
    return _db.snoozeDose(doseId, snoozedUntil);
  }

  Future<void> updateDoseStatus(int doseId, String status) {
    return _db.updateDoseStatus(doseId, status);
  }

  // ── Streaks ───────────────────────────────────────────────────────────

  Future<StreakRecord?> getGlobalStreak() => _db.getGlobalStreak();
  Future<StreakRecord?> getMedicineStreak(int medicineId) =>
      _db.getMedicineStreak(medicineId);

  // ── Helpers ───────────────────────────────────────────────────────────

  /// Parse times from a reminder rule's JSON string.
  static List<TimeOfDay> parseTimesOfDay(String json) {
    final List<dynamic> list = jsonDecode(json);
    return list.map((s) {
      final parts = (s as String).split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }).toList();
  }

  /// Parse active days from a reminder rule's JSON string.
  static List<int> parseActiveDays(String json) {
    final List<dynamic> list = jsonDecode(json);
    return list.map((d) => d as int).toList();
  }
}

// ── Provider ────────────────────────────────────────────────────────────────

final medicineRepositoryProvider = Provider<MedicineRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return MedicineRepository(db);
});
