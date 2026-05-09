import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/medicine_repository.dart';
import '../../domain/services/reminder_scheduler.dart';
import '../../features/today/today_providers.dart';

class AddMedicineScreen extends ConsumerStatefulWidget {
  final int? editMedicineId;

  const AddMedicineScreen({super.key, this.editMedicineId});

  @override
  ConsumerState<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends ConsumerState<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _instructionsController = TextEditingController();

  String _selectedEmoji = '💊';
  int _selectedColor = AppConstants.medicineColors[0];
  ScheduleType _scheduleType = ScheduleType.fixedTimes;
  List<TimeOfDay> _selectedTimes = [const TimeOfDay(hour: 9, minute: 0)];
  int _intervalHours = 8;
  List<int> _selectedDays = [1, 2, 3, 4, 5, 6, 7]; // All days
  ReminderStyle _reminderStyle = ReminderStyle.normal;
  bool _persistentReminder = true;
  bool _urgencyEmojis = true;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.editMedicineId != null) {
      _isEditing = true;
      _loadMedicine();
    }
  }

  Future<void> _loadMedicine() async {
    final db = ref.read(databaseProvider);
    final medicine = await db.getMedicineById(widget.editMedicineId!);
    final rules = await db.getRulesForMedicine(medicine.id);

    setState(() {
      _nameController.text = medicine.name;
      _dosageController.text = medicine.dosage ?? '';
      _instructionsController.text = medicine.instructions ?? '';
      _selectedEmoji = medicine.emoji;
      _selectedColor = medicine.color;

      if (rules.isNotEmpty) {
        final rule = rules.first;
        _scheduleType = ScheduleType.values.firstWhere(
          (s) => s.name == rule.scheduleType,
          orElse: () => ScheduleType.fixedTimes,
        );
        _selectedTimes = MedicineRepository.parseTimesOfDay(rule.timesOfDay);
        _intervalHours = rule.intervalHours ?? 8;
        _selectedDays = MedicineRepository.parseActiveDays(rule.activeDaysOfWeek);
        _reminderStyle = ReminderStyle.values.firstWhere(
          (s) => s.name == rule.reminderStyle,
          orElse: () => ReminderStyle.normal,
        );
        _persistentReminder = rule.persistentUntilConfirmed;
        _urgencyEmojis = rule.urgencyEmojisEnabled;
        _startDate = rule.startDate;
        _endDate = rule.endDate;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MediMateTheme.backgroundGreenTint,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Medicine' : 'Add Medicine'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Name field
            _buildSectionTitle('Medicine Name *'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g., Vitamin D, Blood pressure pill',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Name is required' : null,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 20),

            // Dosage field
            _buildSectionTitle('Dosage / Description'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _dosageController,
              decoration: const InputDecoration(
                hintText: 'e.g., 1 tablet, 500 mg, After breakfast',
              ),
            ),
            const SizedBox(height: 20),

            // Emoji selector
            _buildSectionTitle('Emoji'),
            const SizedBox(height: 8),
            _EmojiSelector(
              selected: _selectedEmoji,
              onSelect: (e) => setState(() => _selectedEmoji = e),
            ),
            const SizedBox(height: 20),

            // Color selector
            _buildSectionTitle('Color'),
            const SizedBox(height: 8),
            _ColorSelector(
              selected: _selectedColor,
              onSelect: (c) => setState(() => _selectedColor = c),
            ),
            const SizedBox(height: 24),

            // Schedule type
            _buildSectionTitle('Reminder Schedule'),
            const SizedBox(height: 8),
            _ScheduleTypeSelector(
              selected: _scheduleType,
              onSelect: (t) => setState(() => _scheduleType = t),
            ),
            const SizedBox(height: 16),

            // Schedule details based on type
            _buildScheduleDetails(),
            const SizedBox(height: 20),

            // Reminder style
            _buildSectionTitle('Reminder Style'),
            const SizedBox(height: 8),
            _ReminderStyleSelector(
              selected: _reminderStyle,
              onSelect: (s) => setState(() => _reminderStyle = s),
            ),
            const SizedBox(height: 20),

            // Toggles
            _buildToggle(
              'Keep reminder visible until I confirm',
              _persistentReminder,
              (v) => setState(() => _persistentReminder = v),
            ),
            _buildToggle(
              'Use fun urgency emojis',
              _urgencyEmojis,
              (v) => setState(() => _urgencyEmojis = v),
            ),
            const SizedBox(height: 20),

            // Instructions
            _buildSectionTitle('Additional Instructions'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _instructionsController,
              decoration: const InputDecoration(
                hintText: 'e.g., Take with food, Avoid dairy',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(_isEditing ? 'Update Medicine' : 'Save Medicine'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: MediMateTheme.textDark,
            fontWeight: FontWeight.w600,
          ),
    );
  }

  Widget _buildScheduleDetails() {
    switch (_scheduleType) {
      case ScheduleType.fixedTimes:
        return _FixedTimesEditor(
          times: _selectedTimes,
          onChanged: (times) => setState(() => _selectedTimes = times),
        );
      case ScheduleType.interval:
        return _IntervalEditor(
          intervalHours: _intervalHours,
          startTime: _selectedTimes.isNotEmpty
              ? _selectedTimes.first
              : const TimeOfDay(hour: 8, minute: 0),
          endTime: _selectedTimes.length > 1
              ? _selectedTimes.last
              : const TimeOfDay(hour: 22, minute: 0),
          onIntervalChanged: (h) => setState(() => _intervalHours = h),
          onStartChanged: (t) => setState(() {
            if (_selectedTimes.isEmpty) {
              _selectedTimes = [t, const TimeOfDay(hour: 22, minute: 0)];
            } else {
              _selectedTimes[0] = t;
            }
          }),
          onEndChanged: (t) => setState(() {
            if (_selectedTimes.length < 2) {
              _selectedTimes.add(t);
            } else {
              _selectedTimes[1] = t;
            }
          }),
        );
      case ScheduleType.selectedDays:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DaySelector(
              selected: _selectedDays,
              onChanged: (days) => setState(() => _selectedDays = days),
            ),
            const SizedBox(height: 12),
            _FixedTimesEditor(
              times: _selectedTimes,
              onChanged: (times) => setState(() => _selectedTimes = times),
            ),
          ],
        );
    }
  }

  Widget _buildToggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        title: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        value: value,
        onChanged: onChanged,
        activeThumbColor: MediMateTheme.primaryGreen,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTimes.isEmpty && _scheduleType != ScheduleType.interval) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one reminder time')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(medicineRepositoryProvider);
      final scheduler = ref.read(reminderSchedulerProvider);

      int medicineId;
      if (_isEditing) {
        await repo.updateMedicine(
          id: widget.editMedicineId!,
          name: _nameController.text.trim(),
          dosage: _dosageController.text.trim().isEmpty
              ? null
              : _dosageController.text.trim(),
          instructions: _instructionsController.text.trim().isEmpty
              ? null
              : _instructionsController.text.trim(),
          emoji: _selectedEmoji,
          color: _selectedColor,
        );
        medicineId = widget.editMedicineId!;
        // Delete old rules and doses
        await repo.deleteRulesForMedicine(medicineId);
      } else {
        medicineId = await repo.addMedicine(
          name: _nameController.text.trim(),
          dosage: _dosageController.text.trim().isEmpty
              ? null
              : _dosageController.text.trim(),
          instructions: _instructionsController.text.trim().isEmpty
              ? null
              : _instructionsController.text.trim(),
          emoji: _selectedEmoji,
          color: _selectedColor,
        );
      }

      // Prepare times for the rule
      List<TimeOfDay> ruleTimes;
      if (_scheduleType == ScheduleType.interval) {
        // Store start/end times
        ruleTimes = [
          _selectedTimes.isNotEmpty
              ? _selectedTimes.first
              : const TimeOfDay(hour: 8, minute: 0),
          _selectedTimes.length > 1
              ? _selectedTimes.last
              : const TimeOfDay(hour: 22, minute: 0),
        ];
      } else {
        ruleTimes = _selectedTimes;
      }

      // Add the reminder rule
      await repo.addReminderRule(
        medicineId: medicineId,
        scheduleType: _scheduleType,
        timesOfDay: ruleTimes,
        intervalHours: _scheduleType == ScheduleType.interval ? _intervalHours : null,
        activeDaysOfWeek: _scheduleType == ScheduleType.selectedDays
            ? _selectedDays
            : [1, 2, 3, 4, 5, 6, 7],
        startDate: _startDate,
        endDate: _endDate,
        reminderStyle: _reminderStyle,
        persistentUntilConfirmed: _persistentReminder,
        urgencyEmojisEnabled: _urgencyEmojis,
      );

      // Generate today's doses & schedule notifications
      await scheduler.generateDosesForDate(DateTime.now());
      await scheduler.scheduleNotificationsForDate(DateTime.now());

      // Invalidate providers to refresh UI
      ref.invalidate(todayDosesProvider);
      ref.invalidate(todayInitProvider);
      ref.invalidate(allMedicinesProvider);
      ref.invalidate(activeMedicinesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing
                ? 'Medicine updated! 💊'
                : 'Medicine added! 🎉'),
            backgroundColor: MediMateTheme.successGreen,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Medicine'),
        content: const Text(
          'Are you sure you want to delete this medicine and all its reminders?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(medicineRepositoryProvider);
      await repo.deleteMedicine(widget.editMedicineId!);
      ref.invalidate(todayDosesProvider);
      ref.invalidate(allMedicinesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Medicine deleted')),
        );
        context.pop();
      }
    }
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _EmojiSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;

  const _EmojiSelector({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: AppConstants.medicineEmojis.map((emoji) {
        final isSelected = emoji == selected;
        return GestureDetector(
          onTap: () => onSelect(emoji),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? MediMateTheme.primaryGreen.withValues(alpha: 0.15)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? MediMateTheme.primaryGreen
                    : Colors.grey.shade200,
                width: isSelected ? 2 : 1,
              ),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
        );
      }).toList(),
    );
  }
}

class _ColorSelector extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;

  const _ColorSelector({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: AppConstants.medicineColors.map((colorInt) {
        final isSelected = colorInt == selected;
        return GestureDetector(
          onTap: () => onSelect(colorInt),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Color(colorInt),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? MediMateTheme.textDark : Colors.transparent,
                width: isSelected ? 3 : 0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Color(colorInt).withValues(alpha: 0.4),
                        blurRadius: 8,
                      )
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }
}

class _ScheduleTypeSelector extends StatelessWidget {
  final ScheduleType selected;
  final ValueChanged<ScheduleType> onSelect;

  const _ScheduleTypeSelector(
      {required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: ScheduleType.values.map((type) {
        final isSelected = type == selected;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: type != ScheduleType.values.last ? 8 : 0,
            ),
            child: GestureDetector(
              onTap: () => onSelect(type),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? MediMateTheme.primaryGreen
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? MediMateTheme.primaryGreen
                        : Colors.grey.shade200,
                  ),
                ),
                child: Text(
                  type.displayName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : MediMateTheme.textMedium,
                    fontFamily: 'Outfit',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _FixedTimesEditor extends StatelessWidget {
  final List<TimeOfDay> times;
  final ValueChanged<List<TimeOfDay>> onChanged;

  const _FixedTimesEditor({required this.times, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...times.asMap().entries.map((entry) {
              final idx = entry.key;
              final time = entry.value;
              return InputChip(
                avatar: const Icon(Icons.access_time, size: 16),
                label: Text(
                  '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                ),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (picked != null) {
                    final updated = List<TimeOfDay>.from(times);
                    updated[idx] = picked;
                    onChanged(updated);
                  }
                },
                onDeleted: times.length > 1
                    ? () {
                        final updated = List<TimeOfDay>.from(times);
                        updated.removeAt(idx);
                        onChanged(updated);
                      }
                    : null,
              );
            }),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: const Text('Add time'),
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 12, minute: 0),
                );
                if (picked != null) {
                  onChanged([...times, picked]);
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _IntervalEditor extends StatelessWidget {
  final int intervalHours;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final ValueChanged<int> onIntervalChanged;
  final ValueChanged<TimeOfDay> onStartChanged;
  final ValueChanged<TimeOfDay> onEndChanged;

  const _IntervalEditor({
    required this.intervalHours,
    required this.startTime,
    required this.endTime,
    required this.onIntervalChanged,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Every ', style: TextStyle(fontFamily: 'Outfit')),
              DropdownButton<int>(
                value: intervalHours,
                items: [2, 3, 4, 6, 8, 12]
                    .map((h) => DropdownMenuItem(
                        value: h, child: Text('$h hours')))
                    .toList(),
                onChanged: (v) => onIntervalChanged(v ?? 8),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  dense: true,
                  title: const Text('From', style: TextStyle(fontSize: 13)),
                  trailing: Text(
                    '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: startTime,
                    );
                    if (picked != null) onStartChanged(picked);
                  },
                ),
              ),
              Expanded(
                child: ListTile(
                  dense: true,
                  title: const Text('To', style: TextStyle(fontSize: 13)),
                  trailing: Text(
                    '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: endTime,
                    );
                    if (picked != null) onEndChanged(picked);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  const _DaySelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (index) {
        final dayNum = index + 1;
        final isSelected = selected.contains(dayNum);
        return GestureDetector(
          onTap: () {
            final updated = List<int>.from(selected);
            if (isSelected) {
              updated.remove(dayNum);
            } else {
              updated.add(dayNum);
              updated.sort();
            }
            onChanged(updated);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isSelected
                  ? MediMateTheme.primaryGreen
                  : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? MediMateTheme.primaryGreen
                    : Colors.grey.shade300,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              AppConstants.dayAbbreviations[index].substring(0, 2),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : MediMateTheme.textMedium,
                fontFamily: 'Outfit',
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ReminderStyleSelector extends StatelessWidget {
  final ReminderStyle selected;
  final ValueChanged<ReminderStyle> onSelect;

  const _ReminderStyleSelector(
      {required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: ReminderStyle.values.map((style) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: RadioListTile<ReminderStyle>(
            value: style,
            groupValue: selected,
            onChanged: (v) => onSelect(v!),
            title: Text(
              style.displayName,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontFamily: 'Outfit',
              ),
            ),
            subtitle: Text(
              style.description,
              style: TextStyle(
                fontSize: 12,
                color: MediMateTheme.textLight,
                fontFamily: 'Outfit',
              ),
            ),
            fillColor: WidgetStateProperty.all(MediMateTheme.primaryGreen),
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }).toList(),
    );
  }
}
