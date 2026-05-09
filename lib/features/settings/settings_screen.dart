import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../domain/services/reminder_scheduler.dart';
import '../today/today_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _urgencyEmojis = true;
  bool _persistentReminders = true;
  int _snoozeDuration = AppConstants.defaultSnoozeDurationMinutes;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _urgencyEmojis = prefs.getBool(AppConstants.keyUrgencyEmojisEnabled) ?? true;
      _persistentReminders = prefs.getBool(AppConstants.keyPersistentReminders) ?? true;
      _snoozeDuration = prefs.getInt(AppConstants.keyDefaultSnoozeDuration) ?? 10;
    });
  }

  Future<void> _savePref(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is int) await prefs.setInt(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MediMateTheme.backgroundGreenTint,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text('Settings', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: MediMateTheme.primaryGreen, fontWeight: FontWeight.w700)),
            ),

            _SectionTitle('Notifications'),
            _SettingsCard(children: [
              ListTile(
                leading: Icon(Icons.notifications, color: MediMateTheme.primaryGreen),
                title: const Text('Notification Permissions'),
                subtitle: const Text('Check and manage permissions'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _requestPermissions(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: Icon(Icons.push_pin, color: MediMateTheme.primaryGreen),
                title: const Text('Persistent reminders'),
                subtitle: const Text('Keep notification visible until confirmed (Android)'),
                value: _persistentReminders,
                onChanged: (v) {
                  setState(() => _persistentReminders = v);
                  _savePref(AppConstants.keyPersistentReminders, v);
                },
                activeThumbColor: MediMateTheme.primaryGreen,
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: Icon(Icons.emoji_emotions, color: MediMateTheme.primaryGreen),
                title: const Text('Fun urgency emojis'),
                subtitle: const Text('Show emoji indicators based on urgency'),
                value: _urgencyEmojis,
                onChanged: (v) {
                  setState(() => _urgencyEmojis = v);
                  _savePref(AppConstants.keyUrgencyEmojisEnabled, v);
                },
                activeThumbColor: MediMateTheme.primaryGreen,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.snooze, color: MediMateTheme.primaryGreen),
                title: const Text('Default snooze duration'),
                trailing: DropdownButton<int>(
                  value: _snoozeDuration,
                  items: [5, 10, 15, 30].map((m) =>
                    DropdownMenuItem(value: m, child: Text('$m min'))).toList(),
                  onChanged: (v) {
                    setState(() => _snoozeDuration = v ?? 10);
                    _savePref(AppConstants.keyDefaultSnoozeDuration, v ?? 10);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 16),

            _SectionTitle('Email Reminders'),
            _SettingsCard(children: [
              ListTile(
                leading: Icon(Icons.email_outlined, color: MediMateTheme.textLight),
                title: const Text('Email Reminders'),
                subtitle: Text(
                  'Email reminders require cloud/backend setup and are not active in this offline version.',
                  style: TextStyle(fontSize: 12, color: MediMateTheme.textLight),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: MediMateTheme.textLight.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Future', style: TextStyle(fontSize: 11,
                    color: MediMateTheme.textLight, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
            const SizedBox(height: 16),

            _SectionTitle('Demo & Data'),
            _SettingsCard(children: [
              ListTile(
                leading: Icon(Icons.science, color: MediMateTheme.primaryGreen),
                title: const Text('Load demo data'),
                subtitle: const Text('Add sample medicines for testing'),
                onTap: () => _loadDemoData(),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.delete_outline, color: MediMateTheme.accentCoral),
                title: Text('Clear all data', style: TextStyle(color: MediMateTheme.accentCoral)),
                subtitle: const Text('Remove all medicines, reminders, and history'),
                onTap: () => _confirmClearData(),
              ),
            ]),
            const SizedBox(height: 16),

            _SectionTitle('About'),
            _SettingsCard(children: [
              ListTile(
                leading: Icon(Icons.info_outline, color: MediMateTheme.primaryGreen),
                title: const Text('MediMate'),
                subtitle: Text('Version ${AppConstants.appVersion}'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.security, color: MediMateTheme.primaryGreen),
                title: const Text('Privacy'),
                subtitle: Text(AppConstants.privacyNote,
                  style: TextStyle(fontSize: 12, color: MediMateTheme.textMedium)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.medical_information, color: MediMateTheme.primaryGreen),
                title: const Text('Disclaimer'),
                subtitle: Text(AppConstants.disclaimer,
                  style: TextStyle(fontSize: 12, color: MediMateTheme.textMedium)),
              ),
            ]),
            const SizedBox(height: 16),

            // Platform notification info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MediMateTheme.primaryGreen.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('📱 Notification Behavior',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                    color: MediMateTheme.textDark, fontFamily: 'Outfit')),
                const SizedBox(height: 8),
                Text(
                  '• Android: Supports persistent/ongoing notifications that stay until confirmed.\n'
                  '• iOS: Uses standard notifications; repeated reminders at intervals.\n'
                  '• Windows: Uses toast notifications via system notification center.',
                  style: TextStyle(fontSize: 12, color: MediMateTheme.textMedium, height: 1.5),
                ),
              ]),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _requestPermissions() async {
    final notifs = ref.read(notificationServiceProvider);
    final granted = await notifs.requestPermissions();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(granted ? 'Notifications enabled ✅' : 'Notifications not granted. You can enable them in system settings.'),
        backgroundColor: granted ? MediMateTheme.successGreen : MediMateTheme.accentCoral,
      ));
    }
  }

  Future<void> _loadDemoData() async {
    final repo = ref.read(medicineRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);

    // Vitamin D
    final id1 = await repo.addMedicine(name: 'Vitamin D', dosage: '1 tablet', emoji: '☀️', color: 0xFFFFB74D);
    await repo.addReminderRule(medicineId: id1, scheduleType: ScheduleType.fixedTimes,
      timesOfDay: [const TimeOfDay(hour: 9, minute: 0)], startDate: DateTime.now());

    // Magnesium
    final id2 = await repo.addMedicine(name: 'Magnesium', dosage: '500 mg', emoji: '💤', color: 0xFF5C6BC0);
    await repo.addReminderRule(medicineId: id2, scheduleType: ScheduleType.fixedTimes,
      timesOfDay: [const TimeOfDay(hour: 21, minute: 0)], startDate: DateTime.now());

    // Antibiotic
    final id3 = await repo.addMedicine(name: 'Antibiotic', dosage: '1 capsule', instructions: 'Take with food', emoji: '🧪', color: 0xFFE57373);
    await repo.addReminderRule(medicineId: id3, scheduleType: ScheduleType.interval,
      timesOfDay: [const TimeOfDay(hour: 8, minute: 0), const TimeOfDay(hour: 22, minute: 0)],
      intervalHours: 8, startDate: DateTime.now());

    await scheduler.generateDosesForDate(DateTime.now());
    await scheduler.scheduleNotificationsForDate(DateTime.now());

    ref.invalidate(todayDosesProvider);
    ref.invalidate(allMedicinesProvider);
    ref.invalidate(todayInitProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demo data loaded! 🧪'), backgroundColor: MediMateTheme.successGreen));
    }
  }

  Future<void> _confirmClearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text('This will permanently delete all medicines, reminders, and history. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear Everything')),
        ],
      ),
    );

    if (confirmed == true) {
      final db = ref.read(databaseProvider);
      final notifs = ref.read(notificationServiceProvider);
      await db.clearAllData();
      await notifs.cancelAllNotifications();
      ref.invalidate(todayDosesProvider);
      ref.invalidate(allMedicinesProvider);
      ref.invalidate(streakInfoProvider);
      ref.invalidate(todayProgressProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All data cleared')));
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
        color: MediMateTheme.textMedium, fontFamily: 'Outfit', letterSpacing: 0.5)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
