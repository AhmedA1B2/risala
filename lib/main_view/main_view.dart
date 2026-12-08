import 'package:flutter/material.dart';

import 'package:risala/custom/custom_tutorial/tutorial_overlay.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/theme_picker.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/home/home_view.dart';
import 'package:risala/main.dart';
import 'package:risala/my_views/custom_notification/custom_notification_view/custom_notification.dart';
import 'package:risala/my_views/hadith/hadith_view/hadith_view.dart';
import 'package:risala/my_views/qibla/qibla_view/qibla_view.dart';
import 'package:risala/my_views/sabhuh/sabhuh_view/sabhuh_view.dart';
import 'package:risala/streak/streak.dart';
import 'package:risala/streak/video/my_video_player.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/vars/texts.dart';

/// The app shell: five destinations behind a labelled tab bar.
///
/// Reading tabs (Quran, Hadith) stay alive so their scroll position survives
/// a detour; tool tabs (Tasbih, Qibla, Reminders) are built only while shown,
/// which also releases the compass and location sensors.
class MainView extends StatefulWidget {
  const MainView({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> with RouteAware {
  static const String _themeIntroSeenKey = 'hasSeenThemeDialogV2';
  static const int _tabCount = 5;
  static const Set<int> _keptAlive = {0, 1};

  final List<GlobalKey> _tabKeys =
      List.generate(_tabCount, (_) => GlobalKey());
  final GlobalKey _settingsKey = GlobalKey();

  late final StreakController _streak = StreakController();
  late int _index = widget.initialTab.clamp(0, _tabCount - 1);
  late final Set<int> _visited = {_index};

  TutorialOverlay? _tutorial;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    _reloadFontSettings();
    WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame());
  }

  void _reloadFontSettings() {
    quranfontSize = sharedPref.getDouble('valueOfSize2') ?? 36;
    mytitlefontSize = sharedPref.getDouble('valueOfSize') ?? 26;
    quranfontFamily = sharedPref.getString('selectedValue2') ?? 'UthmanicHafs';
  }

  Future<void> _afterFirstFrame() async {
    if (!mounted) return;

    if (sharedPref.getBool('oldUser') != true) {
      // New readers picked a theme during setup; go straight to the tour.
      await sharedPref.setBool(_themeIntroSeenKey, true);
      _startTutorial();
      return;
    }

    // Returning readers hear about the themes once.
    if (sharedPref.getBool(_themeIntroSeenKey) != true) {
      await sharedPref.setBool(_themeIntroSeenKey, true);
      if (!mounted) return;
      await showRisalaSheet<void>(
        context: context,
        title: tr.themeDialogTitle,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(
            RSpace.gutter,
            0,
            RSpace.gutter,
            RSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr.themeDialogDescription, style: ctx.type.bodyMuted),
              const SizedBox(height: RSpace.xl),
              const ThemePicker(),
              const SizedBox(height: RSpace.xl),
              RButton(
                label: S.done,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _startTutorial() {
    _tutorial = TutorialOverlay(
      context: context,
      steps: [
        TutorialStep(key: _tabKeys[0], text: tr.tutorialHome),
        TutorialStep(key: _tabKeys[1], text: tr.tutorialHadith),
        TutorialStep(key: _tabKeys[2], text: tr.tutorialTasbih),
        TutorialStep(key: _tabKeys[3], text: tr.tutorialCompass),
        TutorialStep(key: _tabKeys[4], text: tr.tutorialNotifications),
        TutorialStep(key: _settingsKey, text: tr.tutorialMenu),
      ],
    )..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _tutorial?.dispose();
    _streak.dispose();
    super.dispose();
  }

  @override
  void didPush() => _isVisible = true;

  @override
  void didPopNext() => setState(() => _isVisible = true);

  @override
  void didPushNext() => _isVisible = false;

  @override
  void didPop() => _isVisible = false;

  String _streakVideoPath() {
    final streak = sharedPref.getInt('streakCount') ?? 0;
    final String file = switch (streak) {
      <= 9 => '1',
      <= 29 => '2',
      <= 49 => '3',
      <= 99 => '4',
      _ => '5',
    };
    return 'assets/images/streak/animation/$file.mp4';
  }

  void _handleVideoFinished() {
    sharedPref.setBool('isVideoWatched', true);
    showVideoNotifier.value = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      isGoalCompletedNotifier.value = true;
    });
  }

  void _select(int i) {
    if (i == _index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  Widget _buildTab(int i) {
    return switch (i) {
      // Re-created when the narration or language changes, so search data
      // and names never go stale.
      0 => HomeView(
          key: ValueKey(
            '${sharedPref.getString('riwoya') ?? 'hafs'}-$appLanguage',
          ),
          streak: _streak,
          settingsKey: _settingsKey,
        ),
      1 => HadithView(key: ValueKey(appLanguage)),
      2 => const SabhuhView(),
      3 => const QiblaView(),
      _ => const CustomNotification(),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Settings apply live: rebuild the shell whenever one changes.
    return ListenableBuilder(
      listenable: appSettingsNotifier,
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final tabs = [
      RisalaTab(
        key: _tabKeys[0],
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: S.tabQuran,
      ),
      RisalaTab(
        key: _tabKeys[1],
        icon: Icons.history_edu_outlined,
        activeIcon: Icons.history_edu_rounded,
        label: S.tabHadith,
      ),
      RisalaTab(
        key: _tabKeys[2],
        icon: Icons.blur_circular_outlined,
        activeIcon: Icons.blur_circular_rounded,
        label: S.tabTasbih,
      ),
      RisalaTab(
        key: _tabKeys[3],
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: S.tabQibla,
      ),
      RisalaTab(
        key: _tabKeys[4],
        icon: Icons.notifications_none_rounded,
        activeIcon: Icons.notifications_rounded,
        label: S.tabReminders,
      ),
    ];

    return ValueListenableBuilder<bool>(
      valueListenable: showVideoNotifier,
      builder: (context, showVideo, _) {
        if (showVideo && _isVisible) {
          return MyVideoPlayer(
            video: _streakVideoPath(),
            onFinished: _handleVideoFinished,
          );
        }

        return Scaffold(
          backgroundColor: context.palette.ground,
          // Each tab manages its own insets; the bar floats over the content
          // so the translucent option has something to show through.
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              IndexedStack(
                index: _index,
                children: [
                  for (var i = 0; i < _tabCount; i++)
                    if (i == _index ||
                        (_keptAlive.contains(i) && _visited.contains(i)))
                      TickerMode(enabled: i == _index, child: _buildTab(i))
                    else
                      const SizedBox.shrink(),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: RisalaTabBar(
                  tabs: tabs,
                  index: _index,
                  onChanged: _select,
                  translucent: sharedPref.getBool('checkboxValue') ?? false,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
