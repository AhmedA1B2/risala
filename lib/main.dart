import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:risala/my_views/quran/quran_service/quran_audio_handler.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:risala/Notifications/notification_service.dart';
import 'package:risala/custom/custom_choose%20_lang/custom_choose_lang_view.dart';
import 'package:risala/islamic_themes/istoday_eid.dart';
import 'package:risala/main_view/main_view.dart';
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
  await AudioService.init<QuranAudioHandler>(
    builder: QuranAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.ahmed.risala.audio',
      androidNotificationChannelName: 'تشغيل القرآن الكريم',
      androidNotificationOngoing: true,
    ),
  );
  await Hive.openBox("saved_notifications");
  await NotificationService.instance.init();

  sharedPref = await SharedPreferences.getInstance();
  //
  final today = DateTime.now();

  if (isToDatEid(today)) {
    sharedPref.setBool("isToDatEid", true);
  } else {
    sharedPref.setBool("isToDatEid", false);
  }
  //
  isGoalCompletedNotifier =
      ValueNotifier(sharedPref.getBool("isGoalCompleted") ?? false);

  showVideoNotifier = ValueNotifier(false);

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

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final bool oldUser = sharedPref.getBool("oldUser") ?? false;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorObservers: [routeObserver],
      home: oldUser ? const MainView() : const CustomChooseLangView(),
    );
  }
}

//MediaQuery.of(context).size.width 
//flutter run --release 
//flutter build apk --split-per-abi\ 
//flutter build appbundle
//flutter build appbundle --split-debug-info=debug-info