import 'package:flutter/material.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/custom/custom_choose%20_lang/custom_choose_lang_view.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/islamic_themes/istoday_eid.dart';
import 'package:risala/main_view/main_view.dart';
import 'package:risala/translation/translation.dart';
import 'package:risala/vars/colors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

late SharedPreferences sharedPref;
late ValueNotifier<bool> isGoalCompletedNotifier;
late ValueNotifier<bool> showVideoNotifier;

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox("saved_notifications");
  await NotificationService.instance.init();

  sharedPref = await SharedPreferences.getInstance();

  sharedPref.setBool("isToDatEid", isToDatEid(DateTime.now()));

  isGoalCompletedNotifier =
      ValueNotifier(sharedPref.getBool("isGoalCompleted") ?? false);

  showVideoNotifier = ValueNotifier(false);

  // Loaded once here so every screen can read its strings synchronously.
  await ensureTranslation();
  await NotificationService.instance.loadAllTranslations();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Decided once: later rebuilds (theme, language) must not swap the root.
  late final Widget _home = (sharedPref.getBool("oldUser") ?? false)
      ? const MainView()
      : const CustomChooseLangView();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([themeNotifier, appSettingsNotifier]),
      builder: (context, _) {
        return MaterialApp(
          title: 'Risala',
          debugShowCheckedModeBanner: false,
          navigatorObservers: [routeObserver],
          theme: buildRisalaTheme(themeIndex),
          themeAnimationDuration: RMotion.slow,
          builder: (context, child) => Directionality(
            textDirection:
                appIsRtl ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _home,
        );
      },
    );
  }
}

//flutter run --release
//flutter build apk --split-per-abi
//flutter build appbundle
//flutter build appbundle --split-debug-info=debug-info
