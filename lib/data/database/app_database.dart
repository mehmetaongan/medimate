import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────────────────────

class Medicines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 200)();
  TextColumn get dosage => text().nullable()();
  TextColumn get instructions => text().nullable()();
  TextColumn get emoji => text().withDefault(const Constant('💊'))();
  IntColumn get color => integer().withDefault(const Constant(0xFF2E7D6F))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class ReminderRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId => integer().references(Medicines, #id)();
  TextColumn get scheduleType => text()(); // fixedTimes, interval, selectedDays
  TextColumn get timesOfDay => text().withDefault(const Constant('[]'))(); // JSON array of "HH:mm"
  IntColumn get intervalHours => integer().nullable()();
  TextColumn get activeDaysOfWeek => text().withDefault(const Constant('[]'))(); // JSON array of ints 1-7
  DateTimeColumn get startDate => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get reminderStyle => text().withDefault(const Constant('normal'))();
  BoolColumn get persistentUntilConfirmed => boolean().withDefault(const Constant(true))();
  BoolColumn get urgencyEmojisEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class DoseOccurrences extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId => integer().references(Medicines, #id)();
  IntColumn get reminderRuleId => integer().references(ReminderRules, #id)();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get status => text().withDefault(const Constant('upcoming'))(); // upcoming,due,taken,overdue,missed,snoozed
  DateTimeColumn get takenAt => dateTime().nullable()();
  DateTimeColumn get snoozedUntil => dateTime().nullable()();
  IntColumn get notificationId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class StreakRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId => integer().nullable()(); // null = global streak
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  IntColumn get bestStreak => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastCompletedDate => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

// ── Database ────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [Medicines, ReminderRules, DoseOccurrences, StreakRecords])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  // ── Medicine queries ────────────────────────────────────────────────────

  Future<List<Medicine>> getAllMedicines() => select(medicines).get();

  Stream<List<Medicine>> watchAllMedicines() => select(medicines).watch();

  Stream<List<Medicine>> watchActiveMedicines() {
    return (select(medicines)..where((m) => m.isActive.equals(true))).watch();
  }

  Future<Medicine> getMedicineById(int id) {
    return (select(medicines)..where((m) => m.id.equals(id))).getSingle();
  }

  Future<int> insertMedicine(MedicinesCompanion medicine) {
    return into(medicines).insert(medicine);
  }

  Future<bool> updateMedicine(MedicinesCompanion medicine) {
    return (update(medicines)
          ..where((m) => m.id.equals(medicine.id.value)))
        .write(medicine)
        .then((rows) => rows > 0);
  }

  Future<int> deleteMedicine(int id) {
    return (delete(medicines)..where((m) => m.id.equals(id))).go();
  }

  // ── Reminder rule queries ──────────────────────────────────────────────

  Future<List<ReminderRule>> getRulesForMedicine(int medicineId) {
    return (select(reminderRules)
          ..where((r) => r.medicineId.equals(medicineId)))
        .get();
  }

  Stream<List<ReminderRule>> watchRulesForMedicine(int medicineId) {
    return (select(reminderRules)
          ..where((r) => r.medicineId.equals(medicineId)))
        .watch();
  }

  Future<List<ReminderRule>> getAllActiveRules() {
    return (select(reminderRules)
          ..where((r) => r.isActive.equals(true)))
        .get();
  }

  Future<int> insertRule(ReminderRulesCompanion rule) {
    return into(reminderRules).insert(rule);
  }

  Future<bool> updateRule(ReminderRulesCompanion rule) {
    return (update(reminderRules)
          ..where((r) => r.id.equals(rule.id.value)))
        .write(rule)
        .then((rows) => rows > 0);
  }

  Future<int> deleteRulesForMedicine(int medicineId) {
    return (delete(reminderRules)
          ..where((r) => r.medicineId.equals(medicineId)))
        .go();
  }

  // ── Dose occurrence queries ────────────────────────────────────────────

  Future<List<DoseOccurrence>> getDosesForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (select(doseOccurrences)
          ..where((d) =>
              d.scheduledAt.isBiggerOrEqualValue(startOfDay) &
              d.scheduledAt.isSmallerThanValue(endOfDay))
          ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)]))
        .get();
  }

  Stream<List<DoseOccurrence>> watchDosesForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (select(doseOccurrences)
          ..where((d) =>
              d.scheduledAt.isBiggerOrEqualValue(startOfDay) &
              d.scheduledAt.isSmallerThanValue(endOfDay))
          ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)]))
        .watch();
  }

  Future<List<DoseOccurrence>> getDosesForMedicine(int medicineId) {
    return (select(doseOccurrences)
          ..where((d) => d.medicineId.equals(medicineId))
          ..orderBy([(d) => OrderingTerm.desc(d.scheduledAt)]))
        .get();
  }

  Future<int> insertDose(DoseOccurrencesCompanion dose) {
    return into(doseOccurrences).insert(dose);
  }

  Future<bool> updateDose(DoseOccurrencesCompanion dose) {
    return (update(doseOccurrences)
          ..where((d) => d.id.equals(dose.id.value)))
        .write(dose)
        .then((rows) => rows > 0);
  }

  Future<void> markDoseTaken(int doseId) {
    return (update(doseOccurrences)..where((d) => d.id.equals(doseId))).write(
      DoseOccurrencesCompanion(
        status: const Value('taken'),
        takenAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> snoozeDose(int doseId, DateTime snoozedUntil) {
    return (update(doseOccurrences)..where((d) => d.id.equals(doseId))).write(
      DoseOccurrencesCompanion(
        status: const Value('snoozed'),
        snoozedUntil: Value(snoozedUntil),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateDoseStatus(int doseId, String status) {
    return (update(doseOccurrences)..where((d) => d.id.equals(doseId))).write(
      DoseOccurrencesCompanion(
        status: Value(status),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteDosesForMedicine(int medicineId) {
    return (delete(doseOccurrences)
          ..where((d) => d.medicineId.equals(medicineId)))
        .go();
  }

  Future<int> deleteFutureDosesForRule(int ruleId) {
    return (delete(doseOccurrences)
          ..where((d) =>
              d.reminderRuleId.equals(ruleId) &
              d.scheduledAt.isBiggerThanValue(DateTime.now()) &
              d.status.equals('upcoming')))
        .go();
  }

  /// Get all taken doses in a date range for streak calculation
  Future<List<DoseOccurrence>> getDosesInRange(DateTime start, DateTime end) {
    return (select(doseOccurrences)
          ..where((d) =>
              d.scheduledAt.isBiggerOrEqualValue(start) &
              d.scheduledAt.isSmallerThanValue(end))
          ..orderBy([(d) => OrderingTerm.asc(d.scheduledAt)]))
        .get();
  }

  // ── Streak queries ─────────────────────────────────────────────────────

  Future<StreakRecord?> getGlobalStreak() {
    return (select(streakRecords)
          ..where((s) => s.medicineId.isNull()))
        .getSingleOrNull();
  }

  Future<StreakRecord?> getMedicineStreak(int medicineId) {
    return (select(streakRecords)
          ..where((s) => s.medicineId.equals(medicineId)))
        .getSingleOrNull();
  }

  Future<int> upsertStreak(StreakRecordsCompanion streak) {
    return into(streakRecords).insertOnConflictUpdate(streak);
  }

  // ── Utility ────────────────────────────────────────────────────────────

  Future<void> clearAllData() async {
    await delete(doseOccurrences).go();
    await delete(reminderRules).go();
    await delete(streakRecords).go();
    await delete(medicines).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'medimate.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

// ── Providers ──────────────────────────────────────────────────────────────

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Database must be provided via override');
});
