import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../today/today_providers.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streakAsync = ref.watch(streakInfoProvider);
    final progressAsync = ref.watch(todayProgressProvider);
    final dosesAsync = ref.watch(todayDosesProvider);

    return Scaffold(
      backgroundColor: MediMateTheme.backgroundGreenTint,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text('Progress', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: MediMateTheme.primaryGreen, fontWeight: FontWeight.w700)),
            ),

            // Streak card
            streakAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
              data: (streak) {
                final current = streak['current'] ?? 0;
                final best = streak['best'] ?? 0;
                final msg = current >= 7 ? 'Amazing dedication! 🌟'
                    : current >= 3 ? 'You\'re building a great habit 🌱'
                    : current >= 1 ? 'Keep it up! 💪'
                    : 'Start your streak today! ✨';

                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [MediMateTheme.streakOrange, MediMateTheme.streakGold],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(
                      color: MediMateTheme.streakOrange.withValues(alpha: 0.3),
                      blurRadius: 16, offset: const Offset(0, 6),
                    )],
                  ),
                  child: Column(children: [
                    Text('🔥', style: const TextStyle(fontSize: 48)),
                    const SizedBox(height: 8),
                    Text('$current Day Streak',
                      style: const TextStyle(color: Colors.white, fontSize: 28,
                        fontWeight: FontWeight.w700, fontFamily: 'Outfit')),
                    const SizedBox(height: 4),
                    Text(msg, style: const TextStyle(color: Colors.white70, fontSize: 15, fontFamily: 'Outfit')),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('Best streak: $best days 🏆',
                        style: const TextStyle(color: Colors.white, fontSize: 14,
                          fontWeight: FontWeight.w600, fontFamily: 'Outfit')),
                    ),
                  ]),
                );
              },
            ),
            const SizedBox(height: 20),

            // Today's progress
            progressAsync.when(
              loading: () => const SizedBox(),
              error: (err, stack) => const SizedBox(),
              data: (progress) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Today\'s Progress', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress, minHeight: 12,
                        backgroundColor: MediMateTheme.primaryGreen.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation(
                          progress >= 1.0 ? MediMateTheme.successGreen : MediMateTheme.primaryGreen),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('${(progress * 100).round()}% complete${progress >= 1.0 ? ' — Perfect day! 🌟' : ''}',
                      style: TextStyle(color: MediMateTheme.textMedium, fontSize: 13, fontFamily: 'Outfit')),
                  ]),
                );
              },
            ),
            const SizedBox(height: 16),

            // Today's dose summary
            dosesAsync.when(
              loading: () => const SizedBox(),
              error: (err, stack) => const SizedBox(),
              data: (doses) {
                if (doses.isEmpty) return const SizedBox();
                final taken = doses.where((d) => d.status == 'taken').length;
                final missed = doses.where((d) => d.status == 'missed').length;
                final pending = doses.where((d) => d.status != 'taken' && d.status != 'missed').length;

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Today\'s Summary', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      _StatBadge(label: 'Taken', value: '$taken', emoji: '✅',
                        color: MediMateTheme.successGreen),
                      _StatBadge(label: 'Pending', value: '$pending', emoji: '⏳',
                        color: MediMateTheme.accentAmber),
                      _StatBadge(label: 'Missed', value: '$missed', emoji: '❌',
                        color: MediMateTheme.accentCoral),
                    ]),
                  ]),
                );
              },
            ),
            const SizedBox(height: 16),

            // Encouragement
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: MediMateTheme.primaryGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                const Text('💚', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(child: Text(
                  (AppConstants.encouragementMessages.toList()..shuffle()).first,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: MediMateTheme.primaryGreenDark, fontWeight: FontWeight.w500),
                )),
              ]),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;
  final String emoji;
  final Color color;
  const _StatBadge({required this.label, required this.value, required this.emoji, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        width: 56, height: 56,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
        alignment: Alignment.center,
        child: Text('$emoji\n$value', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3, fontFamily: 'Outfit')),
      ),
      const SizedBox(height: 6),
      Text(label, style: TextStyle(fontSize: 12, color: MediMateTheme.textMedium, fontFamily: 'Outfit')),
    ]);
  }
}
