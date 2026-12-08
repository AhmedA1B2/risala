import 'package:flutter/material.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/translation/translation.dart';
import 'usage_tracker.dart';

/// Owns the daily-usage tracker for as long as the app shell is alive, so the
/// streak keeps counting whichever tab is open.
class StreakController extends ChangeNotifier {
  StreakController() {
    _count = sharedPref.getInt('streakCount') ?? 0;
    _completed = (sharedPref.getInt('todayUsageSeconds') ?? 0) >=
        UsageTracker.requiredSeconds;
    sharedPref.setBool('isGoalCompleted', _completed);
    showVideoNotifier.value = false;
    _syncGoalNotifier(_completed);

    _tracker = UsageTracker(onStreakUpdated: _onStreakUpdated);
    _tracker.init();
  }

  late final UsageTracker _tracker;
  int _count = 0;
  bool _completed = false;
  bool _disposed = false;

  int get count => _count;
  bool get completed => _completed;

  /// Minutes used today, capped at the daily goal.
  int get minutesToday {
    final seconds = sharedPref.getInt('todayUsageSeconds') ?? 0;
    return (seconds ~/ 60).clamp(0, UsageTracker.requiredSeconds ~/ 60);
  }

  static int get goalMinutes => UsageTracker.requiredSeconds ~/ 60;

  void _onStreakUpdated(int count, bool completed) {
    if (_disposed) return;
    _count = count;
    _completed = completed;
    notifyListeners();

    sharedPref.setBool('isGoalCompleted', completed);
    showVideoNotifier.value =
        completed && sharedPref.getBool('isVideoWatched') != true;
    _syncGoalNotifier(completed);
  }

  void _syncGoalNotifier(bool value) {
    if (isGoalCompletedNotifier.value == value) return;
    // Deferred so it never fires while a frame is being built.
    Future.microtask(() {
      if (!_disposed) isGoalCompletedNotifier.value = value;
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _tracker.dispose();
    super.dispose();
  }
}

/// Flame artwork for a streak length. [lit] picks the coloured variant.
String streakImagePath(int count, {required bool lit}) {
  final String file = switch (count) {
    <= 9 => '1.png',
    <= 29 => '2.png',
    <= 49 => '3.png',
    <= 99 => '4.png',
    _ => '5.png',
  };
  return 'assets/images/streak/${lit ? '1' : '0'}/$file';
}

/// The streak counter shown in the Quran header.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.controller});

  final StreakController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Semantics(
          button: true,
          label: '${tr.dailyStreak}: ${controller.count}',
          excludeSemantics: true,
          child: Material(
            color: p.groundFill,
            shape: StadiumBorder(side: BorderSide(color: p.groundLine)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showStreakSheet(context, controller),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    RSpace.md,
                    RSpace.xs,
                    RSpace.lg,
                    RSpace.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        streakImagePath(
                          controller.count,
                          lit: controller.completed,
                        ),
                        width: 22,
                        height: 22,
                      ),
                      const SizedBox(width: RSpace.xs + 2),
                      Text(
                        '${controller.count}',
                        style: context.type.numeral
                            .copyWith(color: p.onGround, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> showStreakSheet(BuildContext context, StreakController c) {
  return showRisalaSheet<void>(
    context: context,
    title: tr.dailyStreak,
    builder: (ctx) => _StreakSheet(controller: c),
  );
}

class _StreakSheet extends StatelessWidget {
  const _StreakSheet({required this.controller});
  final StreakController controller;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final minutes = controller.minutesToday;
    final goal = StreakController.goalMinutes;
    final done = controller.completed;

    const tiers = <({String file, int from, int? to})>[
      (file: '1.png', from: 0, to: 9),
      (file: '2.png', from: 10, to: 29),
      (file: '3.png', from: 30, to: 49),
      (file: '4.png', from: 50, to: 99),
      (file: '5.png', from: 100, to: null),
    ];

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.sm,
        RSpace.gutter,
        RSpace.xxl,
      ),
      children: [
        Row(
          children: [
            Image.asset(
              streakImagePath(controller.count, lit: done),
              width: 64,
              height: 64,
            ),
            const SizedBox(width: RSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${controller.count} '
                    '${controller.count >= 3 && controller.count <= 10 ? tr.daysLabel : tr.dayLabel}',
                    style: t.display.copyWith(fontSize: 30),
                  ),
                  const SizedBox(height: RSpace.xs),
                  Text(
                    done ? S.goalDone : '${S.todayGoal}: ${S.minutesOf(minutes, goal)}',
                    style: t.label.copyWith(
                      color: done ? p.successColor : p.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: RSpace.lg),
        ClipRRect(
          borderRadius: BorderRadius.circular(RRadius.pill),
          child: LinearProgressIndicator(
            value: done ? 1 : minutes / goal,
            minHeight: 6,
            color: done ? p.successColor : p.accent,
            backgroundColor: p.line,
          ),
        ),
        const SizedBox(height: RSpace.lg),
        Text(tr.dailyStreakDescription, style: t.bodyMuted),
        const SizedBox(height: RSpace.lg),
        for (final tier in tiers)
          _TierRow(
            file: tier.file,
            range: tier.to == null
                ? '${tier.from}+ ${tr.dayLabel}'
                : '${tier.from} – ${tier.to} ${tr.dayLabel}',
            unlocked: controller.count >= tier.from,
            current: controller.count >= tier.from &&
                (tier.to == null || controller.count <= tier.to!),
          ),
      ],
    );
  }
}

class _TierRow extends StatelessWidget {
  const _TierRow({
    required this.file,
    required this.range,
    required this.unlocked,
    required this.current,
  });

  final String file;
  final String range;
  final bool unlocked;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(top: RSpace.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: RSpace.md,
        vertical: RSpace.sm + 2,
      ),
      decoration: BoxDecoration(
        color: current ? p.highlight : Colors.transparent,
        borderRadius: BorderRadius.circular(RRadius.md),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/streak/${unlocked ? '1' : '0'}/$file',
            width: 28,
            height: 28,
          ),
          const SizedBox(width: RSpace.lg),
          Expanded(
            child: Text(
              range,
              style: context.type.numeral.copyWith(
                color: unlocked ? p.ink : p.inkMuted,
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
            size: 20,
            color: unlocked ? p.successColor : p.inkMuted,
          ),
        ],
      ),
    );
  }
}
