import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';

class MedicineDetailScreen extends ConsumerWidget {
  final int medicineId;
  const MedicineDetailScreen({super.key, required this.medicineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Medicine>(
      future: ref.read(databaseProvider).getMedicineById(medicineId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final medicine = snapshot.data!;
        final medColor = Color(medicine.color);

        return Scaffold(
          backgroundColor: MediMateTheme.backgroundGreenTint,
          appBar: AppBar(
            title: Text(medicine.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/medicine/${medicine.id}/edit'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [medColor, medColor.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(children: [
                  Text(medicine.emoji, style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(medicine.name,
                    style: const TextStyle(color: Colors.white, fontSize: 24,
                      fontWeight: FontWeight.w700, fontFamily: 'Outfit')),
                  if (medicine.dosage != null && medicine.dosage!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(medicine.dosage!,
                      style: const TextStyle(color: Colors.white70, fontSize: 16, fontFamily: 'Outfit')),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(medicine.isActive ? '● Active' : '○ Inactive',
                      style: const TextStyle(color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w500, fontFamily: 'Outfit')),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              if (medicine.instructions != null && medicine.instructions!.isNotEmpty) ...[
                _InfoCard(icon: Icons.info_outline, title: 'Instructions', content: medicine.instructions!),
                const SizedBox(height: 12),
              ],

              // Schedule
              FutureBuilder<List<ReminderRule>>(
                future: ref.read(databaseProvider).getRulesForMedicine(medicineId),
                builder: (context, ruleSnap) {
                  if (!ruleSnap.hasData || ruleSnap.data!.isEmpty) return const SizedBox();
                  final rule = ruleSnap.data!.first;
                  final type = ScheduleType.values.firstWhere(
                    (s) => s.name == rule.scheduleType, orElse: () => ScheduleType.fixedTimes);
                  final times = MedicineRepository.parseTimesOfDay(rule.timesOfDay);
                  String text;
                  if (type == ScheduleType.fixedTimes) {
                    text = 'Daily at ${times.map((t) => '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}').join(', ')}';
                  } else if (type == ScheduleType.interval) {
                    text = 'Every ${rule.intervalHours ?? 8} hours';
                  } else {
                    final days = MedicineRepository.parseActiveDays(rule.activeDaysOfWeek);
                    text = days.map((d) => AppConstants.dayAbbreviations[d-1]).join(', ');
                  }
                  return _InfoCard(icon: Icons.schedule, title: 'Schedule', content: text);
                },
              ),
              const SizedBox(height: 12),

              // Streak
              FutureBuilder<StreakRecord?>(
                future: ref.read(databaseProvider).getMedicineStreak(medicineId),
                builder: (context, streakSnap) {
                  final s = streakSnap.data;
                  return _InfoCard(icon: Icons.local_fire_department, title: 'Streak',
                    content: 'Current: ${s?.currentStreak ?? 0} days\nBest: ${s?.bestStreak ?? 0} days');
                },
              ),
              const SizedBox(height: 12),

              // History
              FutureBuilder<List<DoseOccurrence>>(
                future: ref.read(databaseProvider).getDosesForMedicine(medicineId),
                builder: (context, doseSnap) {
                  final doses = (doseSnap.data ?? []).take(10).toList();
                  if (doses.isEmpty) return const SizedBox();
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.history, size: 18, color: MediMateTheme.primaryGreen),
                        const SizedBox(width: 8),
                        Text('Recent History', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      ]),
                      const Divider(),
                      ...doses.map((dose) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Text(DoseStatus.values.firstWhere((s) => s.name == dose.status, orElse: () => DoseStatus.upcoming).emoji, style: const TextStyle(fontSize: 16)),
                          const SizedBox(width: 8),
                          Text(DateFormat('MMM d, h:mm a').format(dose.scheduledAt),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: MediMateTheme.textMedium)),
                          const Spacer(),
                          Text(DoseStatus.values.firstWhere((s) => s.name == dose.status, orElse: () => DoseStatus.upcoming).displayName,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                              color: dose.status == 'taken' ? MediMateTheme.successGreen : dose.status == 'missed' ? MediMateTheme.accentCoral : MediMateTheme.textMedium, fontFamily: 'Outfit')),
                        ]),
                      )),
                    ]),
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;
  const _InfoCard({required this.icon, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: MediMateTheme.primaryGreen),
          const SizedBox(width: 8),
          Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 8),
        Text(content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: MediMateTheme.textMedium)),
      ]),
    );
  }
}
