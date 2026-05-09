import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../domain/services/reminder_scheduler.dart';
import '../../domain/services/streak_service.dart';
import '../../core/notifications/notification_service.dart';
import 'today_providers.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize today's data
    Future.microtask(() {
      ref.read(todayInitProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dosesAsync = ref.watch(todayDosesProvider);
    final medicinesAsync = ref.watch(allMedicinesProvider);
    final streakAsync = ref.watch(streakInfoProvider);
    final progressAsync = ref.watch(todayProgressProvider);

    return Scaffold(
      backgroundColor: MediMateTheme.backgroundGreenTint,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(todayInitProvider);
            ref.invalidate(todayDosesProvider);
          },
          child: CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: MediMateTheme.primaryGreen,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('EEEE, MMMM d').format(DateTime.now()),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: MediMateTheme.textMedium,
                            ),
                      ),
                    ],
                  ),
                ),
              ),

              // Status card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: _StatusCard(
                    dosesAsync: dosesAsync,
                    streakAsync: streakAsync,
                    progressAsync: progressAsync,
                  ),
                ),
              ),

              // Dose list
              dosesAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: Center(child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  )),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('Error loading doses: $e'),
                  ),
                ),
                data: (doses) {
                  if (doses.isEmpty) {
                    return SliverToBoxAdapter(
                      child: _EmptyState(
                        onAddMedicine: () => context.push('/medicine/add'),
                      ),
                    );
                  }

                  final medicineMap = medicinesAsync.whenOrNull(
                    data: (meds) => {for (final m in meds) m.id: m},
                  ) ?? {};

                  // Sort: active first, then by time
                  final sortedDoses = List<DoseOccurrence>.from(doses)
                    ..sort((a, b) {
                      final aActive = _isActive(a.status);
                      final bActive = _isActive(b.status);
                      if (aActive && !bActive) return -1;
                      if (!aActive && bActive) return 1;
                      return a.scheduledAt.compareTo(b.scheduledAt);
                    });

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final dose = sortedDoses[index];
                          final medicine = medicineMap[dose.medicineId];
                          return _DoseCard(
                            dose: dose,
                            medicine: medicine,
                            onTake: () => _markTaken(dose),
                            onSnooze: () => _snoozeDose(dose),
                          );
                        },
                        childCount: sortedDoses.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/medicine/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add Medicine'),
      ),
    );
  }

  bool _isActive(String status) {
    return status == 'upcoming' ||
        status == 'due' ||
        status == 'overdue' ||
        status == 'snoozed';
  }

  Future<void> _markTaken(DoseOccurrence dose) async {
    final repo = ref.read(medicineRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    final streakService = ref.read(streakServiceProvider);

    await repo.markDoseTaken(dose.id);
    await scheduler.cancelNotificationsForDose(dose);
    await streakService.updateStreaks();

    ref.invalidate(todayDosesProvider);
    ref.invalidate(streakInfoProvider);
    ref.invalidate(todayProgressProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Dose confirmed. Nice job! 🎉'),
          backgroundColor: MediMateTheme.successGreen,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _snoozeDose(DoseOccurrence dose) async {
    final repo = ref.read(medicineRepositoryProvider);
    await repo.snoozeDose(dose.id, AppConstants.defaultSnoozeDurationMinutes);

    // Schedule a new notification for the snooze time
    final notifs = ref.read(notificationServiceProvider);
    final medicines = ref.read(allMedicinesProvider).valueOrNull ?? [];
    final medicine = medicines.firstWhere(
      (m) => m.id == dose.medicineId,
      orElse: () => medicines.first,
    );

    final snoozeTime = DateTime.now()
        .add(const Duration(minutes: AppConstants.defaultSnoozeDurationMinutes));
    final notifId =
        NotificationService.generateNotificationId(dose.medicineId, snoozeTime);

    await notifs.scheduleNotification(
      id: notifId,
      title: '⏰ Snoozed reminder: ${medicine.name}',
      body: 'Time to take your ${medicine.name}!',
      scheduledTime: snoozeTime,
      payload: '${dose.id}',
    );

    ref.invalidate(todayDosesProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Snoozed for ${AppConstants.defaultSnoozeDurationMinutes} minutes 💤'),
          backgroundColor: MediMateTheme.primaryGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

// ── Status Card ──────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final AsyncValue<List<DoseOccurrence>> dosesAsync;
  final AsyncValue<Map<String, int>> streakAsync;
  final AsyncValue<double> progressAsync;

  const _StatusCard({
    required this.dosesAsync,
    required this.streakAsync,
    required this.progressAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MediMateTheme.primaryGreen,
            MediMateTheme.primaryGreenLight,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: MediMateTheme.primaryGreen.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status text
          dosesAsync.when(
            loading: () => const Text(
              'Loading...',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            error: (err, stack) => const Text(
              'Error loading status',
              style: TextStyle(color: Colors.white70),
            ),
            data: (doses) {
              final statusText = _getStatusText(doses);
              return Text(
                statusText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Outfit',
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Progress bar
          progressAsync.when(
            loading: () => const LinearProgressIndicator(
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation(Colors.white),
            ),
            error: (err, stack) => const SizedBox(),
            data: (progress) => Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(progress * 100).round()}% complete',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    streakAsync.when(
                      loading: () => const SizedBox(),
                      error: (err, stack) => const SizedBox(),
                      data: (streak) {
                        final current = streak['current'] ?? 0;
                        if (current == 0) return const SizedBox();
                        return Text(
                          '$current day streak ${AppConstants.emojiStreak}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Outfit',
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(List<DoseOccurrence> doses) {
    if (doses.isEmpty) return 'No doses scheduled today 😌';

    final taken = doses.where((d) => d.status == 'taken').length;
    final pending = doses.where((d) =>
        d.status == 'due' || d.status == 'overdue' || d.status == 'snoozed').length;
    final upcoming = doses.where((d) => d.status == 'upcoming').length;
    final total = doses.length;

    if (taken == total) return 'All doses taken! Perfect day! 🌟';
    if (pending > 0) return '$pending dose${pending > 1 ? 's' : ''} waiting for confirmation 💊';
    if (upcoming > 0) return '$upcoming dose${upcoming > 1 ? 's' : ''} coming soon ⏰';
    return 'You\'re all set for now 😊';
  }
}

// ── Dose Card ────────────────────────────────────────────────────────────────

class _DoseCard extends StatelessWidget {
  final DoseOccurrence dose;
  final Medicine? medicine;
  final VoidCallback onTake;
  final VoidCallback onSnooze;

  const _DoseCard({
    required this.dose,
    required this.medicine,
    required this.onTake,
    required this.onSnooze,
  });

  @override
  Widget build(BuildContext context) {
    final status = DoseStatus.values.firstWhere(
      (s) => s.name == dose.status,
      orElse: () => DoseStatus.upcoming,
    );
    final isTaken = status == DoseStatus.taken;
    final isMissed = status == DoseStatus.missed;
    final isOverdue = status == DoseStatus.overdue;

    final urgencyEmoji = _getUrgencyEmoji(dose.scheduledAt, status);
    final medColor = Color(medicine?.color ?? 0xFF2E7D6F);

    return AnimatedOpacity(
      opacity: isTaken ? 0.6 : 1.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isTaken
              ? MediMateTheme.successGreen.withValues(alpha: 0.08)
              : isOverdue
                  ? MediMateTheme.accentCoral.withValues(alpha: 0.06)
                  : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isOverdue
              ? Border.all(color: MediMateTheme.accentCoral.withValues(alpha: 0.3), width: 1)
              : null,
          boxShadow: isTaken
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Emoji / color indicator
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isTaken
                      ? MediMateTheme.successGreen.withValues(alpha: 0.15)
                      : medColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  isTaken
                      ? '✅'
                      : (medicine?.emoji ?? '💊'),
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: 14),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            medicine?.name ?? 'Medicine',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  decoration: isTaken
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                          ),
                        ),
                        Text(
                          urgencyEmoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14,
                            color: MediMateTheme.textLight),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat('h:mm a').format(dose.scheduledAt),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: MediMateTheme.textMedium,
                              ),
                        ),
                        if (medicine?.dosage != null &&
                            medicine!.dosage!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(color: MediMateTheme.textLight),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              medicine!.dosage!,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: MediMateTheme.textMedium,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isTaken && dose.takenAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Taken at ${DateFormat('h:mm a').format(dose.takenAt!)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: MediMateTheme.successGreen,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                    if (status == DoseStatus.snoozed &&
                        dose.snoozedUntil != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Snoozed until ${DateFormat('h:mm a').format(dose.snoozedUntil!)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: MediMateTheme.accentAmber,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ],
                ),
              ),

              // Action buttons
              if (!isTaken && !isMissed) ...[
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ActionButton(
                      onPressed: onTake,
                      icon: Icons.check_circle_outline,
                      label: 'Take',
                      color: MediMateTheme.successGreen,
                    ),
                    const SizedBox(height: 6),
                    _ActionButton(
                      onPressed: onSnooze,
                      icon: Icons.snooze,
                      label: 'Snooze',
                      color: MediMateTheme.textLight,
                      small: true,
                    ),
                  ],
                ),
              ],
              if (isTaken)
                Icon(Icons.check_circle, color: MediMateTheme.successGreen, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  String _getUrgencyEmoji(DateTime scheduledAt, DoseStatus status) {
    if (status == DoseStatus.taken) return AppConstants.emojiTaken;
    if (status == DoseStatus.missed) return '❌';
    if (status == DoseStatus.snoozed) return '💤';

    final diff = scheduledAt.difference(DateTime.now());
    return AppConstants.getUrgencyEmoji(diff);
  }
}

class _ActionButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final Color color;
  final bool small;

  const _ActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 12,
          vertical: small ? 4 : 8,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: small ? 14 : 18, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: small ? 11 : 13,
                fontWeight: FontWeight.w600,
                color: color,
                fontFamily: 'Outfit',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAddMedicine;

  const _EmptyState({required this.onAddMedicine});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 60),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MediMateTheme.primaryGreen.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.medication_outlined,
              size: 56,
              color: MediMateTheme.primaryGreen.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No medications yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: MediMateTheme.textDark,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first medicine and let MediMate remind you.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: MediMateTheme.textMedium,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAddMedicine,
            icon: const Icon(Icons.add),
            label: const Text('Add Medicine'),
          ),
        ],
      ),
    );
  }
}
