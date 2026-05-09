import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';

/// Service for calculating and updating streak statistics.
class StreakService {
  final AppDatabase _db;

  StreakService(this._db);

  /// Update the global streak and medicine-specific streaks after a dose action.
  Future<void> updateStreaks() async {
    await _updateGlobalStreak();
    // Update per-medicine streaks
    final medicines = await _db.getAllMedicines();
    for (final med in medicines) {
      await _updateMedicineStreak(med.id);
    }
  }

  Future<void> _updateGlobalStreak() async {
    final today = DateTime.now();
    int currentStreak = 0;

    // Count backwards from today
    for (int daysBack = 0; daysBack < 365; daysBack++) {
      final date = today.subtract(Duration(days: daysBack));
      final completed = await _isDayFullyCompleted(date);

      if (daysBack == 0 && !completed) {
        // Today might not be done yet; check if all scheduled doses so far are taken
        final partialOk = await _isTodayOnTrack(date);
        if (partialOk) {
          // Don't break streak if today is still on track
          continue;
        }
        break;
      }

      if (completed) {
        currentStreak++;
      } else if (daysBack > 0) {
        break;
      }
    }

    // Get existing streak record
    final existing = await _db.getGlobalStreak();
    final bestStreak = existing != null
        ? (currentStreak > existing.bestStreak ? currentStreak : existing.bestStreak)
        : currentStreak;

    await _db.upsertStreak(StreakRecordsCompanion(
      id: existing != null ? Value(existing.id) : const Value.absent(),
      currentStreak: Value(currentStreak),
      bestStreak: Value(bestStreak),
      lastCompletedDate: Value(DateTime.now()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  Future<void> _updateMedicineStreak(int medicineId) async {
    final today = DateTime.now();
    int currentStreak = 0;

    for (int daysBack = 0; daysBack < 365; daysBack++) {
      final date = today.subtract(Duration(days: daysBack));
      final completed =
          await _isMedicineDayCompleted(medicineId, date);

      if (daysBack == 0 && !completed) {
        final partialOk = await _isMedicineTodayOnTrack(medicineId, date);
        if (partialOk) continue;
        break;
      }

      if (completed) {
        currentStreak++;
      } else if (daysBack > 0) {
        break;
      }
    }

    final existing = await _db.getMedicineStreak(medicineId);
    final bestStreak = existing != null
        ? (currentStreak > existing.bestStreak ? currentStreak : existing.bestStreak)
        : currentStreak;

    await _db.upsertStreak(StreakRecordsCompanion(
      id: existing != null ? Value(existing.id) : const Value.absent(),
      medicineId: Value(medicineId),
      currentStreak: Value(currentStreak),
      bestStreak: Value(bestStreak),
      lastCompletedDate: Value(DateTime.now()),
      updatedAt: Value(DateTime.now()),
    ));
  }

  /// Check if all scheduled doses for a date are taken.
  Future<bool> _isDayFullyCompleted(DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    if (doses.isEmpty) return false;
    return doses.every((d) => d.status == 'taken');
  }

  /// Check if today is still on track (all past due doses are taken).
  Future<bool> _isTodayOnTrack(DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    if (doses.isEmpty) return true;

    final now = DateTime.now();
    final pastDoses = doses.where((d) => d.scheduledAt.isBefore(now));
    if (pastDoses.isEmpty) return true;
    return pastDoses.every((d) => d.status == 'taken');
  }

  Future<bool> _isMedicineDayCompleted(int medicineId, DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    final medDoses = doses.where((d) => d.medicineId == medicineId).toList();
    if (medDoses.isEmpty) return false;
    return medDoses.every((d) => d.status == 'taken');
  }

  Future<bool> _isMedicineTodayOnTrack(int medicineId, DateTime date) async {
    final doses = await _db.getDosesForDate(date);
    final medDoses = doses.where((d) => d.medicineId == medicineId).toList();
    if (medDoses.isEmpty) return true;

    final now = DateTime.now();
    final pastDoses = medDoses.where((d) => d.scheduledAt.isBefore(now));
    if (pastDoses.isEmpty) return true;
    return pastDoses.every((d) => d.status == 'taken');
  }

  /// Get today's completion percentage.
  Future<double> getTodayProgress() async {
    final doses = await _db.getDosesForDate(DateTime.now());
    if (doses.isEmpty) return 1.0;
    final taken = doses.where((d) => d.status == 'taken').length;
    return taken / doses.length;
  }

  /// Get global streak info as a map.
  Future<Map<String, int>> getStreakInfo() async {
    final streak = await _db.getGlobalStreak();
    return {
      'current': streak?.currentStreak ?? 0,
      'best': streak?.bestStreak ?? 0,
    };
  }
}

// ── Provider ────────────────────────────────────────────────────────────────

final streakServiceProvider = Provider<StreakService>((ref) {
  final db = ref.watch(databaseProvider);
  return StreakService(db);
});
