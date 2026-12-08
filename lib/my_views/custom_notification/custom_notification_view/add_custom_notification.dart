import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/translation/translation.dart';

/// Opens the "new reminder" sheet. Resolves to true once one was saved.
Future<bool?> showAddReminderSheet(BuildContext context) {
  return showRisalaSheet<bool>(
    context: context,
    title: S.newReminder,
    expand: true,
    builder: (_) => const AddCustomNotification(),
  );
}

/// A reminder needs three things: a time, a title and the days it repeats.
/// The time starts at now and the days at "every day", so the common case
/// is: type a title, save.
class AddCustomNotification extends StatefulWidget {
  const AddCustomNotification({super.key});

  @override
  State<AddCustomNotification> createState() => _AddCustomNotificationState();
}

class _AddCustomNotificationState extends State<AddCustomNotification> {
  final TextEditingController controllerOfTitle = TextEditingController();
  final TextEditingController controllerOfBody = TextEditingController();

  // Week starts on Friday here; values are DateTime weekday numbers.
  static const List<int> _dayNumbers = [5, 6, 7, 1, 2, 3, 4];

  TimeOfDay _time = TimeOfDay.now();
  final Set<int> _days = {..._dayNumbers};
  String? _titleError;
  String? _dayError;
  bool _saving = false;

  // iOS will not store a reminder until notifications are allowed.
  bool _blocked = false;

  List<String> get _dayLabels => [
        tr.friday,
        tr.saturday,
        tr.sunday,
        tr.monday,
        tr.tuesday,
        tr.wednesday,
        tr.thursday,
      ];

  @override
  void dispose() {
    controllerOfTitle.dispose();
    controllerOfBody.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  void _toggleDay(int day) {
    HapticFeedback.selectionClick();
    setState(() {
      _days.contains(day) ? _days.remove(day) : _days.add(day);
      _dayError = null;
    });
  }

  void _toggleAll() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_days.length == 7) {
        _days.clear();
      } else {
        _days.addAll(_dayNumbers);
      }
      _dayError = null;
    });
  }

  Future<void> _save() async {
    final title = controllerOfTitle.text.trim();
    setState(() {
      _titleError = title.isEmpty ? S.titleRequired : null;
      _dayError = _days.isEmpty ? S.dayRequired : null;
    });
    if (_titleError != null || _dayError != null) return;

    setState(() => _saving = true);
    try {
      // Asked here, where the reason is obvious.
      final service = NotificationService.instance;
      await service.requestPermissions();
      if (Platform.isIOS && !await service.areNotificationsAllowed()) {
        // Refused earlier: only the Settings app can change it now, so say
        // that instead of failing silently.
        if (mounted) {
          setState(() {
            _saving = false;
            _blocked = true;
          });
        }
        return;
      }
      if (mounted && _blocked) setState(() => _blocked = false);
      await NotificationService.instance.scheduledNotification(
        title: title,
        body: controllerOfBody.text.trim(),
        hour: _time.hour,
        minute: _time.minute,
        daysOfWeek: [
          for (final d in _dayNumbers)
            if (_days.contains(d)) d,
        ],
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Failed to schedule reminder: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showRisalaSnack(context, S.loadFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final labels = _dayLabels;

    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.sm,
              RSpace.gutter,
              RSpace.xl,
            ),
            children: [
              Semantics(
                button: true,
                label: '${tr.chooseTime}: ${S.time(_time.hour, _time.minute)}',
                excludeSemantics: true,
                child: Material(
                  color: p.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(RRadius.md),
                    side: BorderSide(color: p.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _pickTime,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RSpace.lg,
                        vertical: RSpace.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr.time, style: t.caption),
                                Text(
                                  S.time(_time.hour, _time.minute),
                                  style: t.numeral.copyWith(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.schedule_rounded, color: p.accent),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: RSpace.xl),
              Text(S.reminderTitle, style: t.label),
              const SizedBox(height: RSpace.sm),
              TextField(
                controller: controllerOfTitle,
                maxLength: 18,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
                decoration: InputDecoration(
                  hintText: tr.addNotificationTitle,
                  errorText: _titleError,
                  fillColor: p.surface,
                ),
              ),
              const SizedBox(height: RSpace.sm),
              Text(S.reminderMessage, style: t.label),
              const SizedBox(height: RSpace.sm),
              TextField(
                controller: controllerOfBody,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: tr.addNotificationBody,
                  fillColor: p.surface,
                ),
              ),
              const SizedBox(height: RSpace.xl),
              Text(S.repeatOn, style: t.label),
              const SizedBox(height: RSpace.md),
              Wrap(
                spacing: RSpace.sm,
                runSpacing: RSpace.sm,
                children: [
                  _DayChip(
                    label: S.everyDay,
                    selected: _days.length == 7,
                    onTap: _toggleAll,
                  ),
                  for (var i = 0; i < 7; i++)
                    _DayChip(
                      label: labels[i],
                      selected: _days.contains(_dayNumbers[i]),
                      onTap: () => _toggleDay(_dayNumbers[i]),
                    ),
                ],
              ),
              if (_dayError != null)
                Padding(
                  padding: const EdgeInsets.only(top: RSpace.sm),
                  child: Text(
                    _dayError!,
                    style: t.caption.copyWith(color: p.dangerColor),
                  ),
                ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.md,
              RSpace.gutter,
              MediaQuery.paddingOf(context).bottom + RSpace.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_blocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RSpace.sm),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          color: p.dangerColor,
                          size: 20,
                        ),
                        const SizedBox(width: RSpace.sm),
                        Expanded(
                          child: Text(
                            S.notificationsOff,
                            style: t.caption.copyWith(color: p.ink),
                          ),
                        ),
                        TextButton(
                          onPressed: openAppSettings,
                          child: Text(S.enable),
                        ),
                      ],
                    ),
                  ),
                RButton(
                  label: S.saveReminder,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        // Tinted rather than solid: Save stays the only filled block here.
        color: selected ? p.highlight : p.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.accent : p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RSpace.lg,
                vertical: RSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_rounded, size: 16, color: p.accent),
                    const SizedBox(width: RSpace.xs),
                  ],
                  Text(
                    label,
                    style: context.type.label.copyWith(
                      color: selected ? p.ink : p.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
