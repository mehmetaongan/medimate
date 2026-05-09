import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../domain/services/reminder_scheduler.dart';
import '../../domain/services/streak_service.dart';

/// Provider for today's dose list.
final todayDosesProvider = StreamProvider<List<DoseOccurrence>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  return repo.watchDosesForDate(DateTime.now());
});

/// Provider for all medicines (for resolving dose → medicine info).
final allMedicinesProvider = StreamProvider<List<Medicine>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  return repo.watchAllMedicines();
});

/// Provider for active medicines only.
final activeMedicinesProvider = StreamProvider<List<Medicine>>((ref) {
  final repo = ref.watch(medicineRepositoryProvider);
  return repo.watchActiveMedicines();
});

/// Provider for today's progress (0.0 to 1.0).
final todayProgressProvider = FutureProvider<double>((ref) async {
  // Re-watch doses to auto-refresh
  ref.watch(todayDosesProvider);
  final streakService = ref.watch(streakServiceProvider);
  return streakService.getTodayProgress();
});

/// Provider for streak info.
final streakInfoProvider = FutureProvider<Map<String, int>>((ref) async {
  ref.watch(todayDosesProvider);
  final streakService = ref.watch(streakServiceProvider);
  return streakService.getStreakInfo();
});

/// Provider to initialize today's data (generate doses, reconcile, schedule).
final todayInitProvider = FutureProvider<void>((ref) async {
  final scheduler = ref.watch(reminderSchedulerProvider);
  final now = DateTime.now();
  await scheduler.generateDosesForDate(now);
  await scheduler.reconcileDoseStatuses(now);
  await scheduler.scheduleNotificationsForDate(now);
});
