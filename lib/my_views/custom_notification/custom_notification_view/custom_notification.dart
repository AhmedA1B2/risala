import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/Notifications/saved_notification.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/my_views/custom_notification/custom_notification_view/add_custom_notification.dart';
import 'package:risala/translation/translation.dart';

/// The Reminders tab: what is scheduled, when, and one obvious way to add
/// another.
class CustomNotification extends StatefulWidget {
  const CustomNotification({super.key});

  @override
  State<CustomNotification> createState() => _CustomNotificationState();
}

class _CustomNotificationState extends State<CustomNotification> {
  List<SavedNotification> savedList = [];
  bool isLoading = true;
  bool _failed = false;
  bool _allowed = true;

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      final list = await NotificationService.instance.getSavedNotifications();
      final allowed =
          await NotificationService.instance.areNotificationsAllowed();
      list.sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
      );
      if (!mounted) return;
      setState(() {
        savedList = list;
        _allowed = allowed;
        isLoading = false;
        _failed = false;
      });
    } catch (e) {
      debugPrint('Failed to load reminders: $e');
      if (!mounted) return;
      setState(() {
        isLoading = false;
        _failed = true;
      });
    }
  }

  Future<void> _add() async {
    final saved = await showAddReminderSheet(context);
    if (saved != true || !mounted) return;
    await loadNotifications();
    if (!mounted) return;
    showRisalaSnack(
      context,
      S.reminderSaved,
      icon: Icons.notifications_active_outlined,
    );
  }

  Future<void> _delete(SavedNotification item) async {
    final ok = await confirmDestructive(
      context: context,
      title: '${S.delete}: ${item.title}',
      body: S.cannotUndo,
      confirmLabel: S.delete,
      cancelLabel: S.cancel,
    );
    if (!ok) return;
    await NotificationService.instance.cancelNotification(item.id);
    if (!mounted) return;
    setState(() => savedList.removeWhere((e) => e.id == item.id));
    showRisalaSnack(context, S.reminderDeleted);
  }

  Future<void> _deleteAll() async {
    final ok = await confirmDestructive(
      context: context,
      title: S.deleteAllQuestion,
      body: S.cannotUndo,
      confirmLabel: S.deleteAll,
      cancelLabel: S.cancel,
    );
    if (!ok) return;
    await NotificationService.instance.cancelAllNotifications();
    if (!mounted) return;
    setState(() => savedList = []);
  }

  Future<void> _enableNotifications() async {
    final granted = await NotificationService.instance.requestPermissions();
    if (!granted) {
      // Already refused once: only the system settings can change it.
      await openAppSettings();
    }
    if (!mounted) return;
    final allowed =
        await NotificationService.instance.areNotificationsAllowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  @override
  Widget build(BuildContext context) {
    return GroundScaffold(
      title: S.tabReminders,
      actions: [
        if (savedList.length > 1)
          RIconButton(
            icon: Icons.delete_sweep_outlined,
            tooltip: S.deleteAll,
            onGround: true,
            onPressed: _deleteAll,
          ),
      ],
      body: isLoading
          ? const RSkeletonList(rows: 4)
          : _failed
              ? RStateView(
                  icon: Icons.error_outline_rounded,
                  title: S.loadFailed,
                  actionLabel: MaterialLocalizations.of(context)
                      .refreshIndicatorSemanticLabel,
                  onAction: loadNotifications,
                )
              : savedList.isEmpty
                  ? Padding(
                      padding: EdgeInsets.only(bottom: tabBarInset(context)),
                      child: RStateView(
                        icon: Icons.notifications_none_rounded,
                        title: S.remindersEmptyTitle,
                        body: S.remindersEmptyBody,
                        actionLabel: S.newReminder,
                        onAction: _add,
                      ),
                    )
                  : _buildList(context),
    );
  }

  Widget _buildList(BuildContext context) {
    final p = context.palette;
    return Stack(
      children: [
        ListView.separated(
          padding: EdgeInsets.only(
            top: RSpace.sm,
            bottom: tabBarInset(context) + 96,
          ),
          itemCount: savedList.length + (_allowed ? 0 : 1),
          separatorBuilder: (_, i) => (!_allowed && i == 0)
              ? const SizedBox.shrink()
              : const RDivider(),
          itemBuilder: (context, index) {
            if (!_allowed) {
              if (index == 0) {
                return _PermissionNote(onEnable: _enableNotifications);
              }
              index -= 1;
            }
            final item = savedList[index];
            return _ReminderRow(item: item, onDelete: () => _delete(item));
          },
        ),
        Positioned(
          left: RSpace.gutter,
          right: RSpace.gutter,
          bottom: tabBarInset(context) + RSpace.lg,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(RRadius.md),
              boxShadow: [
                BoxShadow(
                  color: p.surface.withValues(alpha: 0.9),
                  blurRadius: 24,
                  spreadRadius: 12,
                ),
              ],
            ),
            child: RButton(
              label: S.newReminder,
              icon: Icons.add_rounded,
              onPressed: _add,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.item, required this.onDelete});

  final SavedNotification item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final days = item.days.length >= 7
        ? S.everyDay
        : item.days.join(appLanguage == 'ar' ? '، ' : ', ');

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        RSpace.gutter,
        RSpace.lg,
        RSpace.sm,
        RSpace.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.time(item.hour, item.minute),
                  style: t.numeral.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w300,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: RSpace.xs),
                Text(item.title, style: t.label.copyWith(fontSize: 16)),
                if (item.body.trim().isNotEmpty) ...[
                  const SizedBox(height: RSpace.xxs),
                  Text(item.body, style: t.bodyMuted),
                ],
                const SizedBox(height: RSpace.xs),
                Text(days, style: t.caption.copyWith(color: p.accent)),
              ],
            ),
          ),
          RIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: S.delete,
            color: p.inkMuted,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _PermissionNote extends StatelessWidget {
  const _PermissionNote({required this.onEnable});
  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        RSpace.lg,
        RSpace.sm,
        RSpace.lg,
        RSpace.sm,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(
        RSpace.lg,
        RSpace.sm,
        RSpace.sm,
        RSpace.sm,
      ),
      decoration: BoxDecoration(
        color: p.highlight,
        borderRadius: BorderRadius.circular(RRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_off_outlined, color: p.accent),
          const SizedBox(width: RSpace.md),
          Expanded(
            child: Text(
              S.notificationsOff,
              style: context.type.body.copyWith(fontSize: 15),
            ),
          ),
          TextButton(onPressed: onEnable, child: Text(S.enable)),
        ],
      ),
    );
  }
}
