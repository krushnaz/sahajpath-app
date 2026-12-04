import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/widgets/settings_widgets.dart';

/// Weekly report day (ISO 1-7); null when dismissed.
Future<int?> pickWeekday(BuildContext context, int current) =>
    showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (var day = 1; day <= 7; day++)
              ListTile(
                title: Text(ParentSettingsStrings.weekdayName(day)),
                trailing: day == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(day),
              ),
          ],
        ),
      ),
    );

/// Quiet hours (start, end); null when cancelled.
Future<(int, int)?> pickQuietHours(BuildContext context, int start, int end) =>
    showDialog<(int, int)>(
      context: context,
      builder: (context) {
        var from = start;
        var to = end;
        DropdownButton<int> hours(int value, ValueChanged<int> onChanged) =>
            DropdownButton<int>(
              value: value,
              items: [
                for (var h = 0; h < 24; h++)
                  DropdownMenuItem(
                    value: h,
                    child: Text(ParentSettingsStrings.hourLabel(h)),
                  ),
              ],
              onChanged: (v) => v == null ? null : onChanged(v),
            );
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text(ParentSettingsStrings.quietHours),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text(ParentSettingsStrings.from)),
                    hours(from, (v) => setState(() => from = v)),
                  ],
                ),
                Row(
                  children: [
                    const Expanded(child: Text(ParentSettingsStrings.to)),
                    hours(to, (v) => setState(() => to = v)),
                  ],
                ),
                Gap.xs,
                Text(ParentSettingsStrings.timesInIst, style: AppText.caption),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(ParentSettingsStrings.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop((from, to)),
                child: const Text(ParentSettingsStrings.save),
              ),
            ],
          ),
        );
      },
    );

/// One child's daily goal, study days and study time. Pops `true` after a successful save.
class ChildScheduleSheet extends StatefulWidget {
  const ChildScheduleSheet({
    super.key,
    required this.schedule,
    required this.onSave,
  });

  final ChildStudySchedule schedule;
  final Future<Failure?> Function(ChildScheduleUpdate update) onSave;

  /// Daily goal choices in minutes (the server accepts 5-240).
  static const goalChoices = [15, 30, 45, 60, 90, 120, 180, 240];

  @override
  State<ChildScheduleSheet> createState() => _ChildScheduleSheetState();
}

class _ChildScheduleSheetState extends State<ChildScheduleSheet> {
  late int? _goal = widget.schedule.dailyGoalMinutes;
  late final Set<int> _days = {...widget.schedule.studyDays};
  late TimeOfDay? _time = widget.schedule.hasTime
      ? TimeOfDay(
          hour: widget.schedule.studyHour!,
          minute: widget.schedule.studyMinute!,
        )
      : null;
  var _saving = false;
  String? _error;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 17, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final days = _days.toList()..sort();
    final time = _time;
    // No days or no time = no schedule (the server clears it).
    final clear = days.isEmpty || time == null;
    final failure = await widget.onSave(
      ChildScheduleUpdate(
        studentId: widget.schedule.studentId,
        dailyGoalMinutes: _goal,
        studyDays: clear ? const [] : days,
        studyHour: clear ? null : time.hour,
        studyMinute: clear ? null : time.minute,
        clearStudyTime: clear,
      ),
    );
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = preferencesFailureMessage(failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = {...ChildScheduleSheet.goalChoices, ?_goal}.toList()..sort();
    return SafeArea(
      child: SingleChildScrollView(
        padding: AppSpacing.pagePadding.add(
          const EdgeInsets.only(bottom: AppSpacing.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ParentSettingsStrings.scheduleTitle(widget.schedule.name),
              style: AppText.title,
            ),
            const SettingsSectionLabel(ParentSettingsStrings.dailyGoal),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final g in goals)
                  SelectChip(
                    label: ParentSettingsStrings.minutesValue(g),
                    dense: true,
                    selected: _goal == g,
                    onTap: () => setState(() => _goal = g),
                  ),
              ],
            ),
            const SettingsSectionLabel(ParentSettingsStrings.studyDays),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (var day = 1; day <= 7; day++)
                  SelectChip(
                    key: ValueKey('study-day-$day'),
                    label: ParentSettingsStrings.weekdayShort(day),
                    dense: true,
                    selected: _days.contains(day),
                    onTap: () => setState(
                      () => _days.contains(day)
                          ? _days.remove(day)
                          : _days.add(day),
                    ),
                  ),
              ],
            ),
            const SettingsSectionLabel(ParentSettingsStrings.studyTime),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _time == null
                        ? ParentSettingsStrings.notSet
                        : ParentSettingsStrings.clock(
                            _time!.hour,
                            _time!.minute,
                          ),
                    style: AppText.label,
                  ),
                ),
                if (_time != null)
                  TextButton(
                    onPressed: () => setState(() => _time = null),
                    child: const Text(ParentSettingsStrings.clear),
                  ),
                TextButton(
                  onPressed: _pickTime,
                  child: const Text(ParentSettingsStrings.studyTime),
                ),
              ],
            ),
            Text(
              '${ParentSettingsStrings.scheduleNeedsBoth} '
              '${ParentSettingsStrings.timesInIst}',
              style: AppText.caption,
            ),
            if (_error case final error?) ...[
              Gap.sm,
              Text(
                error,
                style: AppText.bodySmall.copyWith(color: AppColors.danger),
              ),
            ],
            Gap.md,
            PrimaryButton(
              label: ParentSettingsStrings.save,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
