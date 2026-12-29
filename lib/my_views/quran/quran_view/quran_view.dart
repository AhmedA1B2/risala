import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:risala/audio/quran_audio_handler.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/models/reciters/hafs/reciters_hafs.dart';
import 'package:risala/models/reciters/qaloun/reciters_qaloun.dart';
import 'package:risala/models/sura.dart';
import 'package:risala/models/tafsir.dart';
import 'package:risala/my_views/quran/custom/custom_surah_page.dart';
import 'package:risala/my_views/quran/custom/custom_surah_page_for_ss.dart';
import 'package:risala/my_views/quran/quran_service/quran_audio_service/hafs/quran_hafs_audio_service.dart';
import 'package:risala/my_views/quran/quran_service/quran_audio_service/qaloun/quran_qaloun_audio_service.dart';
import 'package:risala/my_views/quran/quran_service/tafsir_ayah_alignment.dart';
import 'package:risala/translation/translation.dart';

enum _PlaybackKind { none, surah, ayah, word }

class QuranView extends StatefulWidget {
  const QuranView({
    super.key,
    required this.surahNumber,
    required this.x,
    this.searchedVerse,
  });

  final int surahNumber;
  final int? searchedVerse;
  final int x;

  @override
  State<QuranView> createState() => _QuranViewState();
}

class _QuranViewState extends State<QuranView> {
  late final QuranHafsAudioService _audioService =
      QuranHafsAudioService(player: quranAudioHandler.player);
  late final QuranQalounAudioService _audioService2 =
      QuranQalounAudioService(player: quranAudioHandler.player);
  bool isPlayingHafsAyah = false;
  bool isPlayingQalounAyah = false;

  final ScrollController _scrollController = ScrollController();

  bool isitplay = false;
  bool isPlayerPause = false;
  late int surahNumber = widget.surahNumber;

  IconData iconData = Icons.play_arrow;
  IconData iconDataPause = Icons.pause_rounded;
  bool isloading = false;

  final Map<int, BuildContext> verseContexts = {};
  int? highlightedWordVerse;
  int? highlightedVerse;
  int? highlightedWord;
  int? ayasaved = sharedPref.getInt('ayasaved');
  int? surahsaved = sharedPref.getInt('surahsaved');
  String? surahName;

  double? positionsOfMusic;
  double? sizeoficonOfMusic;
  String onOff = tr.turnOn;
  List<Surah> _index = const [];
  bool isPlayingAyah = false;

  List<RecitersHafs> recitersHafs = [];
  RecitersHafs? selectedReciterHafs;
  List<RecitersQaloun> recitersQaloun = [];
  RecitersQaloun? selectedReciterQaloun;

  bool isDownloading = false;
  double downloadProgress = 0;
  bool isDownloaded = false;

  // مراقبة التحميل حتى لا تبقى شاشة التحميل عالقة
  Timer? _loadingWatchdog;
  int? _loadingWatchdogRequestId;

  // رقم العملية الحالية لمنع ظهور رسالة خطأ بعد أن يضغط المستخدم إيقاف
  int _playRequestId = 0;

  // مهلة فحص الاتصال ومهلة بدء تحميل الصوت
  static const Duration _internetCheckTimeout = Duration(seconds: 4);
  static const Duration _loadingTimeout = Duration(seconds: 8);

  int idOfReciterHafs = sharedPref.getInt("idOfReciter") ?? 4;
  String urlOfReciterHafs = sharedPref.getString("urlOfReciterHafs") ??
      "https://server11.mp3quran.net/shatri/";
  String idOfReciterQaloun = sharedPref.getString("idOfReciterQaloun") ?? "208";
  String urlOfReciterQaloun = sharedPref.getString("urlOfReciterQaloun") ??
      "https://server7.mp3quran.net/dokali/";

  String riwoya = sharedPref.getString("riwoya") ?? "hafs";

  late StreamSubscription<PlayerState> _playerSubscription;
  late StreamSubscription<MediaItem?> _mediaItemSubscription;
  late StreamSubscription<dynamic> _audioServiceEventSubscription;
  int _savedRetry = 0;
  int _searchRetry = 0;

  // حالة عملية الصوت النشطة؛ أحداث أي مشغل آخر يتم تجاهلها.
  AudioPlayer? _activePlayer;
  _PlaybackKind _playbackKind = _PlaybackKind.none;
  bool _isPreparingMainPlayback = false;
  bool _isAyahBusy = false;
  bool _isWordBusy = false;
  Future<void> _audioStopQueue = Future<void>.value();
  Timer? _savedRetryTimer;
  Timer? _searchRetryTimer;

  // تحميل التفسير مرة واحدة لكل لغة بدل فك JSON عند كل إعادة بناء.
  final Map<String, Future<Map<String, String>>> _tafsirDataByLanguage = {};

  Future<void> checkDownloaded() async {
    final int checkedSurah = surahNumber;
    final String checkedRiwoya = riwoya;
    final int checkedHafsReciter = idOfReciterHafs;
    final String checkedQalounReciter = idOfReciterQaloun;
    final String? checkedName = surahName;

    if (checkedName == null || checkedName.isEmpty) {
      if (mounted) setState(() => isDownloaded = false);
      return;
    }

    var downloaded = false;
    try {
      if (checkedRiwoya == "hafs") {
        downloaded = await _audioService.isSurahDownloaded(
          checkedSurah,
          checkedHafsReciter,
          checkedName,
        );
      } else {
        downloaded = await _audioService2.isSurahDownloaded(
          checkedSurah,
          checkedQalounReciter,
          checkedName,
        );
      }
    } catch (_) {
      downloaded = false;
    }

    if (!mounted ||
        checkedSurah != surahNumber ||
        checkedRiwoya != riwoya ||
        checkedHafsReciter != idOfReciterHafs ||
        checkedQalounReciter != idOfReciterQaloun ||
        checkedName != surahName) {
      return;
    }
    setState(() => isDownloaded = downloaded);
  }

  @override
  void initState() {
    super.initState();

    // Both narrations share one AudioPlayer, so one subscription is enough.
    _playerSubscription = _audioService.player.playerStateStream.listen(
      (state) => _handlePlayerState(_audioService.player, state),
      onError: (Object error, StackTrace stack) {
        _handlePlayerError(_audioService.player);
      },
    );
    _mediaItemSubscription =
        quranAudioHandler.mediaItem.listen(_handleMediaItemChanged);
    _audioServiceEventSubscription =
        quranAudioHandler.customEvent.listen(_handleAudioServiceEvent);

    // Restore before the first frame so an active background surah never
    // briefly appears as an idle Play button when the reader is reopened.
    _restorePlaybackState(quranAudioHandler.currentMediaItem);

    unawaited(_initializeView());

    if (widget.x == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => goToSavedVerse());
    } else if (widget.x == 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) => goToSearchedVerse());
    }
  }

  Future<void> _initializeView() async {
    await Future.wait<void>([
      loadSurahName(),
      loadData(),
      _loadIndex(),
    ]);
    if (mounted) {
      await checkDownloaded();
      _restorePlaybackState(quranAudioHandler.currentMediaItem);
    }
  }

  int? _readIntExtra(Map<String, dynamic> extras, String key) {
    final value = extras[key];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  void _handleAudioServiceEvent(dynamic event) {
    if (!mounted || event != QuranAudioHandler.playbackErrorEvent) return;
    ++_playRequestId;
    _resetPlaybackUi();
    _showWeakInternetSnackBar();
  }

  void _handleMediaItemChanged(MediaItem? item) {
    if (!mounted) return;

    if (item == null) {
      if (_activePlayer != null || _playbackKind != _PlaybackKind.none) {
        ++_playRequestId;
        _resetPlaybackUi();
      }
      return;
    }

    final extras = item.extras ?? const <String, dynamic>{};
    if (_readIntExtra(extras, 'surahNumber') != surahNumber) {
      if (_activePlayer != null) {
        ++_playRequestId;
        _resetPlaybackUi();
      }
      return;
    }

    _restorePlaybackState(item);
  }

  void _restorePlaybackState(MediaItem? item) {
    if (!mounted || item == null) return;
    final extras = item.extras ?? const <String, dynamic>{};
    if (_readIntExtra(extras, 'surahNumber') != surahNumber) return;

    final narration = extras['riwoya']?.toString();
    final kind = switch (extras['kind']?.toString()) {
      'surah' => _PlaybackKind.surah,
      'ayah' => _PlaybackKind.ayah,
      'word' => _PlaybackKind.word,
      _ => _PlaybackKind.none,
    };
    if (kind == _PlaybackKind.none ||
        (narration != 'hafs' && narration != 'qaloun')) {
      return;
    }

    final playerState = _audioService.player.playerState;
    final processing = playerState.processingState;
    if (processing == ProcessingState.completed) return;

    final verse = _readIntExtra(extras, 'verseNumber');
    final word = _readIntExtra(extras, 'wordNumber');
    final loading = processing == ProcessingState.idle ||
        processing == ProcessingState.loading ||
        processing == ProcessingState.buffering;
    final paused = kind == _PlaybackKind.surah &&
        quranAudioHandler.hasStartedCurrentItem &&
        !playerState.playing &&
        processing == ProcessingState.ready;

    setState(() {
      _activePlayer = _audioService.player;
      _playbackKind = kind;
      _isPreparingMainPlayback = loading && kind == _PlaybackKind.surah;
      _isAyahBusy = loading && kind == _PlaybackKind.ayah;
      _isWordBusy = loading && kind == _PlaybackKind.word;
      isitplay = kind == _PlaybackKind.surah;
      isloading = loading;
      isPlayerPause = paused;
      isPlayingAyah = kind == _PlaybackKind.ayah;
      isPlayingHafsAyah = kind == _PlaybackKind.ayah && narration == 'hafs';
      isPlayingQalounAyah = kind == _PlaybackKind.ayah && narration == 'qaloun';
      highlightedVerse = verse;
      highlightedWordVerse = kind == _PlaybackKind.word ? verse : null;
      highlightedWord = kind == _PlaybackKind.word ? word : null;
      iconData = isitplay ? Icons.stop : Icons.play_arrow;
      iconDataPause = isPlayerPause ? Icons.play_arrow : Icons.pause_rounded;
      onOff = isitplay ? tr.turnOff : tr.turnOn;
      positionsOfMusic = kind == _PlaybackKind.surah ? null : -30;
      sizeoficonOfMusic = kind == _PlaybackKind.surah ? null : 48;
    });

    if (loading) {
      _startLoadingWatchdog(
        player: _audioService.player,
        requestId: _playRequestId,
      );
    }
  }

  void _resetPlaybackUi() {
    _cancelLoadingWatchdog();
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isPreparingMainPlayback = false;
    _isAyahBusy = false;
    _isWordBusy = false;
    if (!mounted) return;
    setState(() {
      isloading = false;
      isitplay = false;
      isPlayerPause = false;
      isPlayingHafsAyah = false;
      isPlayingQalounAyah = false;
      isPlayingAyah = false;
      positionsOfMusic = null;
      sizeoficonOfMusic = null;
      iconData = Icons.play_arrow;
      iconDataPause = Icons.pause_rounded;
      onOff = tr.turnOn;
    });
  }

  void _publishQuranMediaItem({
    required _PlaybackKind kind,
    required String narration,
    int? verse,
    int? word,
  }) {
    final isHafs = narration == 'hafs';
    final reciterName = isHafs
        ? selectedReciterHafs?.reciterName
        : selectedReciterQaloun?.reciterName;
    final name = surahName?.trim().isNotEmpty == true
        ? surahName!.trim()
        : '$surahNumber';
    final surahTitle =
        appLanguage == 'ar' ? 'سورة $name' : 'Surah $name';
    final title = switch (kind) {
      _PlaybackKind.surah => surahTitle,
      _PlaybackKind.ayah => '${S.ayah(verse ?? 1)} · $surahTitle',
      _PlaybackKind.word =>
        '${S.word} · ${S.ayah(verse ?? 1)} · $surahTitle',
      _PlaybackKind.none => surahTitle,
    };
    quranAudioHandler.setQuranMediaItem(
      QuranAudioHandler.createQuranMediaItem(
        surahNumber: surahNumber,
        riwoya: narration,
        kind: kind.name,
        title: title,
        album: S.tabQuran,
        artist: reciterName?.trim().isNotEmpty == true
            ? reciterName!.trim()
            : S.reciter,
        verseNumber: verse,
        wordNumber: word,
      ),
    );
  }

  void _handlePlayerState(AudioPlayer player, PlayerState state) {
    if (!mounted || !identical(player, _activePlayer)) return;

    final requestId = _playRequestId;
    switch (state.processingState) {
      case ProcessingState.loading:
      case ProcessingState.buffering:
        if (!isloading) setState(() => isloading = true);
        if (_playbackKind != _PlaybackKind.none) {
          _startLoadingWatchdog(player: player, requestId: requestId);
        }
        break;
      case ProcessingState.ready:
        _cancelLoadingWatchdog(requestId: requestId);
        final paused = _playbackKind == _PlaybackKind.surah &&
            quranAudioHandler.hasStartedCurrentItem &&
            !state.playing;
        if (isloading || isPlayerPause != paused) {
          setState(() {
            isloading = false;
            if (_playbackKind == _PlaybackKind.surah) {
              isPlayerPause = paused;
              isitplay = true;
              iconDataPause =
                  paused ? Icons.play_arrow : Icons.pause_rounded;
            }
          });
        }
        break;
      case ProcessingState.completed:
        _cancelLoadingWatchdog(requestId: requestId);
        _finishPlayback(requestId);
        break;
      case ProcessingState.idle:
        // idle is transient while a new source is being prepared. The media
        // item stream, not this state alone, determines the active surah.
        break;
    }
  }

  void _handlePlayerError(AudioPlayer player) {
    if (!mounted || !identical(player, _activePlayer)) return;
    final requestId = _playRequestId;
    _finishPlayback(requestId);
    _showWeakInternetSnackBar();
  }

  Future<bool?> _checkInternetSafely(
    Future<bool> Function() checkInternet,
  ) async {
    try {
      return await checkInternet().timeout(_internetCheckTimeout);
    } on SocketException {
      return false;
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  void _cancelLoadingWatchdog({int? requestId}) {
    if (requestId != null && _loadingWatchdogRequestId != requestId) return;
    _loadingWatchdog?.cancel();
    _loadingWatchdog = null;
    _loadingWatchdogRequestId = null;
  }

  void _startLoadingWatchdog({
    required AudioPlayer player,
    required int requestId,
  }) {
    if (!mounted ||
        requestId != _playRequestId ||
        !identical(player, _activePlayer)) {
      return;
    }
    if (_loadingWatchdog != null &&
        _loadingWatchdog!.isActive &&
        _loadingWatchdogRequestId == requestId) {
      return;
    }

    _cancelLoadingWatchdog();
    _loadingWatchdogRequestId = requestId;
    _loadingWatchdog = Timer(_loadingTimeout, () async {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(player, _activePlayer)) {
        return;
      }

      final state = player.processingState;
      if (state == ProcessingState.ready ||
          state == ProcessingState.completed) {
        _cancelLoadingWatchdog(requestId: requestId);
        if (mounted && requestId == _playRequestId) {
          setState(() => isloading = false);
        }
        return;
      }

      // أبطل العملية قبل إيقاف المشغلات، حتى لا تعيد أحداث الإيقاف حالتها.
      _finishPlayback(requestId);
      await _stopBothPlayersSafely();
      if (!mounted || requestId != _playRequestId) return;
      _showWeakInternetSnackBar();
    });
  }

  Future<void> _stopBothPlayersSafely() {
    // تسلسل عمليات stop يمنع عملية إيقاف أقدم من قطع تشغيل أحدث.
    final next = _audioStopQueue.then((_) async {
      try {
        await _audioService.player.stop();
      } catch (_) {}
    });
    _audioStopQueue = next;
    return next;
  }

  void _finishPlayback(int requestId) {
    if (!mounted || requestId != _playRequestId) return;
    _cancelLoadingWatchdog(requestId: requestId);
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isPreparingMainPlayback = false;
    _isAyahBusy = false;
    _isWordBusy = false;

    _resetPlaybackUi();
    quranAudioHandler.clearQuranMediaItem();
  }

  Future<void> _stopPlayback() async {
    ++_playRequestId;
    _cancelLoadingWatchdog();
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isPreparingMainPlayback = false;
    _isAyahBusy = false;
    _isWordBusy = false;

    if (mounted) {
      setState(() {
        isloading = false;
        isitplay = false;
        isPlayerPause = false;
        isPlayingHafsAyah = false;
        isPlayingQalounAyah = false;
        isPlayingAyah = false;
        positionsOfMusic = null;
        sizeoficonOfMusic = null;
        iconData = Icons.play_arrow;
        iconDataPause = Icons.pause_rounded;
        onOff = tr.turnOn;
      });
    }
    await _stopBothPlayersSafely();
    quranAudioHandler.clearQuranMediaItem();
  }

  Future<void> _queueLocalFilePlayback({
    required int requestId,
    required AudioPlayer player,
    required String filePath,
  }) {
    final next = _audioStopQueue.then((_) async {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(_activePlayer, player)) {
        return;
      }
      try {
        await player.setFilePath(filePath);
      } catch (_) {
        if (mounted &&
            requestId == _playRequestId &&
            identical(_activePlayer, player)) {
          _finishPlayback(requestId);
          _showWeakInternetSnackBar();
        }
        return;
      }
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(_activePlayer, player)) {
        return;
      }
      unawaited(_playConfiguredPlayer(player, requestId));
    });
    _audioStopQueue = next;
    return next;
  }

  Future<void> _playConfiguredPlayer(AudioPlayer player, int requestId) async {
    try {
      await player.play();
    } catch (_) {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(_activePlayer, player)) {
        return;
      }
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  Future<void> _runHafsPlayback(
    int requestId,
    int requestedSurah,
    String requestedUrl,
    String? localFilePath,
  ) async {
    try {
      if (localFilePath != null) {
        await _queueLocalFilePlayback(
          requestId: requestId,
          player: _audioService.player,
          filePath: localFilePath,
        );
      } else {
        await _audioService.playSurah(requestedUrl, requestedSurah);
      }
    } catch (_) {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(_activePlayer, _audioService.player)) {
        return;
      }
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  Future<void> _runQalounPlayback(
    int requestId,
    int requestedSurah,
    String requestedUrl,
    String? localFilePath,
  ) async {
    try {
      if (localFilePath != null) {
        await _queueLocalFilePlayback(
          requestId: requestId,
          player: _audioService2.player,
          filePath: localFilePath,
        );
      } else {
        await _audioService2.playSurah(requestedUrl, requestedSurah);
      }
    } catch (_) {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(_activePlayer, _audioService2.player)) {
        return;
      }
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  @override
  void dispose() {
    _cancelLoadingWatchdog();
    _savedRetryTimer?.cancel();
    _searchRetryTimer?.cancel();
    _playerSubscription.cancel();
    _mediaItemSubscription.cancel();
    _audioServiceEventSubscription.cancel();
    _scrollController.dispose();
    _titleVisible.dispose();
    super.dispose();
  }

  Future<void> loadSurahName() async {
    try {
      final jsonString = await rootBundle.loadString('assets/json/surahs.json');
      final List<dynamic> jsonData = json.decode(jsonString) as List<dynamic>;
      Map<String, dynamic>? surahData;
      for (final item in jsonData) {
        if (item is Map && item['number'] == surahNumber) {
          surahData = Map<String, dynamic>.from(item);
          break;
        }
      }

      if (!mounted) return;
      final language = sharedPref.getString("selectedValue") ?? "ar";
      setState(() {
        if (surahData == null) {
          surahName = '';
        } else if (language == 'ar') {
          surahName = (surahData['name'] as String?) ?? '';
        } else {
          surahName = (surahData['englishName'] as String?) ??
              (surahData['name'] as String?) ??
              '';
        }
      });
    } catch (_) {
      if (mounted) setState(() => surahName = '');
    }
  }

  Future<void> loadData() async {
    try {
      final loadedHafs = await loadRecitersHafs();
      final loadedQaloun = await loadRecitersQalouin();
      if (!mounted) return;

      setState(() {
        recitersHafs = loadedHafs;
        recitersQaloun = loadedQaloun;
        selectedReciterHafs = _findHafsReciter(idOfReciterHafs, loadedHafs);
        selectedReciterQaloun =
            _findQalounReciter(idOfReciterQaloun, loadedQaloun);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        recitersHafs = [];
        recitersQaloun = [];
        selectedReciterHafs = null;
        selectedReciterQaloun = null;
      });
    }
  }

  RecitersHafs? _findHafsReciter(int id, List<RecitersHafs> list) {
    for (final reciter in list) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }

  RecitersQaloun? _findQalounReciter(String id, List<RecitersQaloun> list) {
    for (final reciter in list) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }

  Future<List<RecitersHafs>> loadRecitersHafs() async {
    final jsonString = await rootBundle.loadString(
      'assets/json/reciters/hafs/surah.json',
    );
    final Map<String, dynamic> jsonData =
        json.decode(jsonString) as Map<String, dynamic>;
    final List<dynamic> recitations = jsonData['recitations'] as List<dynamic>;
    return recitations
        .map((item) => RecitersHafs.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<RecitersQaloun>> loadRecitersQalouin() async {
    final jsonString = await rootBundle.loadString(
      'assets/json/reciters/qaloun/surah.json',
    );
    final Map<String, dynamic> jsonData =
        json.decode(jsonString) as Map<String, dynamic>;
    final List<dynamic> recitations = jsonData['recitations'] as List<dynamic>;
    return recitations
        .map((item) => RecitersQaloun.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveMyAya(int verse, int surah, String savedSurahName) async {
    try {
      await sharedPref.setInt('ayasaved', verse);
      await sharedPref.setInt('surahsaved', surah);
      await sharedPref.setString('namesaved', savedSurahName);
    } catch (_) {
      if (!mounted) return;
      _showGeneralSnackBar(S.loadFailed);
      return;
    }

    if (!mounted) return;
    setState(() {
      ayasaved = verse;
      surahsaved = surah;
    });

    _showGeneralSnackBar(tr.saved, icon: Icons.bookmark_added_rounded);
  }

  void _showGeneralSnackBar(String message, {IconData? icon}) {
    if (!mounted) return;
    showRisalaSnack(context, message, icon: icon);
  }

  Future<void> _loadIndex() async {
    try {
      final list = await loadSurahIndex();
      if (mounted) setState(() => _index = list);
    } catch (_) {
      // The header simply shows less detail without the index.
    }
  }

  void _showNoInternetSnackBar() =>
      _showGeneralSnackBar(S.noInternet, icon: Icons.wifi_off_rounded);

  void _showWeakInternetSnackBar() => _showGeneralSnackBar(
        S.audioFailed,
        icon: Icons.signal_wifi_bad_rounded,
      );

  void goToSavedVerse() {
    if (!mounted || _savedRetry >= 10) return;
    final savedAyah = ayasaved;
    if (savedAyah == null || surahsaved != surahNumber) return;

    _savedRetryTimer?.cancel();
    _savedRetryTimer = Timer(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      final ctx = verseContexts[savedAyah];
      if (ctx != null && ctx.mounted) {
        setState(() => highlightedVerse = savedAyah);
        unawaited(Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          alignment: 0.15,
        ));
      } else {
        _savedRetry++;
        goToSavedVerse();
      }
    });
  }

  void goToSearchedVerse() {
    final searchedAyah = widget.searchedVerse;
    if (!mounted || searchedAyah == null || _searchRetry >= 10) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = verseContexts[searchedAyah];
      if (ctx != null && ctx.mounted) {
        setState(() {
          highlightedVerse = searchedAyah;
          highlightedWord = null;
          highlightedWordVerse = null;
        });
        unawaited(Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          alignment: 0.3,
        ));
      } else {
        _searchRetry++;
        _searchRetryTimer?.cancel();
        _searchRetryTimer = Timer(
          const Duration(milliseconds: 180),
          goToSearchedVerse,
        );
      }
    });
  }

  int showTafsir = 0;

  Future<Map<String, String>> _loadTafsirMap(String language) {
    return _tafsirDataByLanguage.putIfAbsent(language, () async {
      final response = await rootBundle.loadString(
        'assets/json/tafsir/$language.json',
      );
      final List<dynamic> data = json.decode(response) as List<dynamic>;
      final map = <String, String>{};
      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;
        final tafsir = Tafsir.fromJson(item);
        map['${tafsir.surah}:${tafsir.ayah}'] = tafsir.tafsir;
      }
      return map;
    });
  }

  Future<String?> getTafsir(int surah, int ayah) async {
    final language = sharedPref.getString("selectedValue") ?? "ar";
    try {
      final map = await _loadTafsirMap(language);

      if (riwoya != 'qaloun') {
        return map['$surah:$ayah'];
      }

      // Qalun and Hafs do not always share the same ayah boundaries.
      // Translate the selected Qalun ayah into the Hafs ayah(s) whose text
      // it contains, without changing the original tafsir JSON files.
      final sourceAyahs =
          await TafsirAyahAlignment.hafsAyahsForQalounAyah(surah, ayah);
      if (sourceAyahs.isEmpty) return null;

      if (sourceAyahs.length == 1) {
        final sourceAyah = sourceAyahs.first;
        final explanation = map['$surah:$sourceAyah'];
        if (explanation == null || sourceAyah == ayah) return explanation;

        final heading = appLanguage == 'ar'
            ? 'رقم الآية في ترقيم حفص: ${S.ayah(sourceAyah)}'
            : 'Hafs verse number: ${S.ayah(sourceAyah)}';
        return '$heading\n$explanation';
      }

      final explanations = <String>[];
      for (final sourceAyah in sourceAyahs) {
        final explanation = map['$surah:$sourceAyah'];
        if (explanation == null || explanation.trim().isEmpty) continue;

        final heading = appLanguage == 'ar'
            ? 'رقم الآية في ترقيم حفص: ${S.ayah(sourceAyah)}'
            : 'Hafs numbering: ${S.ayah(sourceAyah)}';
        explanations.add('$heading\n$explanation');
      }

      return explanations.isEmpty ? null : explanations.join('\n\n');
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------
  // Selection
  // ---------------------------------------------------------------------

  bool _hintSeen = sharedPref.getBool('verseHintSeen') ?? false;

  // Decided once per visit, so the page does not jump when the hint is used.
  late final bool _showHint = !_hintSeen;
  final ValueNotifier<bool> _titleVisible = ValueNotifier<bool>(false);

  Surah? get _surah {
    for (final s in _index) {
      if (s.number == surahNumber) return s;
    }
    return null;
  }

  void _markHintSeen() {
    if (_hintSeen) return;
    _hintSeen = true;
    sharedPref.setBool('verseHintSeen', true);
  }

  void _selectVerse(int? verse) {
    if (verse != null) {
      _markHintSeen();
      HapticFeedback.selectionClick();
    }
    setState(() {
      highlightedVerse = verse;
      highlightedWord = null;
      highlightedWordVerse = null;
    });
  }

  /// A tapped word selects its verse and is remembered, so the action bar
  /// can offer both "listen to the verse" and "listen to this word".
  void _handleWordSelected(String wordKey) {
    if (wordKey.isEmpty) {
      setState(() {
        highlightedWord = null;
        highlightedWordVerse = null;
      });
      return;
    }
    final parts = wordKey.split('-');
    if (parts.length != 2) return;
    final verse = int.tryParse(parts[0]);
    final word = int.tryParse(parts[1]);
    if (verse == null || word == null || verse < 1 || word < 1) return;

    _markHintSeen();
    HapticFeedback.selectionClick();
    setState(() {
      highlightedVerse = verse;
      highlightedWordVerse = verse;
      highlightedWord = word;
    });
  }

  // ---------------------------------------------------------------------
  // Screen
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final selectedWordKey = highlightedWord != null &&
            highlightedWordVerse != null
        ? "$highlightedWordVerse-$highlightedWord"
        : null;

    final Widget page = widget.x != 0
        ? CustomSurahPageForSs(
            surahNumber: surahNumber,
            selectedVerse: highlightedVerse,
            onVerseContext: (verseNum, ctx) => verseContexts[verseNum] = ctx,
            selectedWordKey: selectedWordKey,
            onVerseSelected: _selectVerse,
            onWordSelected: _handleWordSelected,
          )
        : CustomSurahPage(
            surahNumber: surahNumber,
            selectedVerse: highlightedVerse,
            onVerseContext: (verseNum, ctx) => verseContexts[verseNum] = ctx,
            selectedWordKey: selectedWordKey,
            onVerseSelected: _selectVerse,
            onWordSelected: _handleWordSelected,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayForSurface(p)
          .copyWith(systemNavigationBarColor: p.surfaceRaised),
      child: Scaffold(
        backgroundColor: p.surface,
        bottomNavigationBar: AnimatedSwitcher(
          duration: RMotion.base,
          switchInCurve: RMotion.curve,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.bottomCenter,
            children: [...previous, if (current != null) current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: highlightedVerse != null
              ? _buildVerseBar()
              : _buildPlayerBar(),
        ),
        body: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.axis == Axis.vertical && n.depth == 0) {
              _titleVisible.value = n.metrics.pixels > 150;
            }
            return false;
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverAppBar(
                floating: true,
                snap: true,
                automaticallyImplyLeading: false,
                leading: const BackButton(),
                title: ValueListenableBuilder<bool>(
                  valueListenable: _titleVisible,
                  builder: (_, visible, child) => AnimatedOpacity(
                    opacity: visible ? 1 : 0,
                    duration: RMotion.fast,
                    child: child,
                  ),
                  child: Text(surahName ?? ''),
                ),
                actions: [
                  if (Platform.isAndroid) _buildDownloadButton(),
                  const SizedBox(width: RSpace.xs),
                ],
              ),
              SliverToBoxAdapter(
                child: _SurahHeader(
                  surah: _surah,
                  fallbackName: surahName ?? '',
                ),
              ),
              if (_showHint)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      RSpace.gutter,
                      0,
                      RSpace.gutter,
                      RSpace.sm,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.touch_app_outlined,
                          size: 18,
                          color: p.inkMuted,
                        ),
                        const SizedBox(width: RSpace.sm),
                        Expanded(
                          child: Text(
                            S.tapVerseHint,
                            style: context.type.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: page),
              SliverToBoxAdapter(child: _buildSurahNav()),
              const SliverToBoxAdapter(child: SizedBox(height: RSpace.xxxl)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadButton() {
    final p = context.palette;
    if (isDownloading) {
      return SizedBox.square(
        dimension: RSpace.touch,
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              value: downloadProgress <= 0 ? null : downloadProgress,
              strokeWidth: 2.4,
            ),
          ),
        ),
      );
    }
    if (isDownloaded) {
      return Tooltip(
        message: S.downloaded,
        child: SizedBox.square(
          dimension: RSpace.touch,
          child: Icon(Icons.download_done_rounded, color: p.successColor),
        ),
      );
    }
    return RIconButton(
      icon: Icons.download_rounded,
      tooltip: S.download,
      onPressed: _downloadCurrentSurah,
    );
  }

  // ---------------------------------------------------------------------
  // Bottom bars
  // ---------------------------------------------------------------------

  /// Shown while nothing is selected: listen to the whole surah.
  Widget _buildPlayerBar() {
    final p = context.palette;
    final t = context.type;
    final hafs = riwoya == "hafs";
    final active = isitplay || _isPreparingMainPlayback;
    final loading = active && isloading;
    final reciterName = hafs
        ? selectedReciterHafs?.reciterName
        : selectedReciterQaloun?.reciterName;
    final canPause = _playbackKind == _PlaybackKind.surah;

    final String status = !active
        ? S.listenToSurah
        : loading
            ? S.loadingAudio
            : isPlayerPause
                ? S.pause
                : tr.playing;

    return _BottomPanel(
      key: const ValueKey('player'),
      child: Row(
        children: [
          _RoundAction(
            icon: active ? Icons.stop_rounded : Icons.play_arrow_rounded,
            tooltip: active ? S.stop : S.listen,
            loading: loading,
            onPressed: () => _handleMainPlayButton(hafs: hafs),
          ),
          const SizedBox(width: RSpace.md),
          Expanded(
            child: InkWell(
              onTap: _openReciterSheet,
              borderRadius: BorderRadius.circular(RRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: RSpace.xs + 2,
                  horizontal: RSpace.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            (reciterName == null || reciterName.isEmpty)
                                ? S.reciter
                                : reciterName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.label.copyWith(fontSize: 15),
                          ),
                        ),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: p.inkMuted,
                        ),
                      ],
                    ),
                    Text(status, style: t.caption),
                  ],
                ),
              ),
            ),
          ),
          if (canPause)
            RIconButton(
              icon: isPlayerPause
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded,
              tooltip: isPlayerPause ? S.resume : S.pause,
              onPressed: () => _toggleMainPause(
                hafs ? _audioService.player : _audioService2.player,
              ),
            ),
        ],
      ),
    );
  }

  /// Shown while a verse is selected: everything you can do with it.
  Widget _buildVerseBar() {
    final verse = highlightedVerse!;
    final hafs = riwoya == "hafs";
    final ayahActive = _playbackKind == _PlaybackKind.ayah || _isAyahBusy;
    final wordActive = _playbackKind == _PlaybackKind.word || _isWordBusy;
    final bookmarked = ayasaved == verse && surahsaved == surahNumber;

    return _BottomPanel(
      key: const ValueKey('verse'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              OctagramBadge(label: '$verse', size: 36),
              const SizedBox(width: RSpace.md),
              Expanded(
                child: Text(
                  S.ayah(verse),
                  style: context.type.label.copyWith(fontSize: 16),
                ),
              ),
              RIconButton(
                icon: Icons.close_rounded,
                tooltip: S.close,
                onPressed: () => _selectVerse(null),
              ),
            ],
          ),
          const SizedBox(height: RSpace.xs),
          Row(
            children: [
              Expanded(
                child: _BarAction(
                  icon: ayahActive
                      ? Icons.stop_rounded
                      : Icons.volume_up_rounded,
                  label: ayahActive ? S.stop : S.listen,
                  loading: ayahActive && isloading,
                  active: ayahActive,
                  onTap: () => _playSelectedAyah(hafs: hafs),
                ),
              ),
              // Word-by-word audio exists for the Hafs narration only.
              if (hafs && highlightedWord != null)
                Expanded(
                  child: _BarAction(
                    icon: wordActive
                        ? Icons.stop_rounded
                        : Icons.record_voice_over_outlined,
                    label: S.word,
                    loading: wordActive && isloading,
                    active: wordActive,
                    onTap: _playSelectedWord,
                  ),
                ),
              Expanded(
                child: _BarAction(
                  icon: bookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: S.bookmark,
                  active: bookmarked,
                  onTap: () => saveMyAya(verse, surahNumber, surahName ?? ""),
                ),
              ),
              Expanded(
                child: _BarAction(
                  icon: Icons.notes_rounded,
                  label: S.tafsir,
                  onTap: () => _openTafsir(verse),
                ),
              ),
              Expanded(
                child: _BarAction(
                  icon: Icons.copy_rounded,
                  label: S.copy,
                  onTap: copySelectedVerse,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sheets
  // ---------------------------------------------------------------------

  Future<void> _openReciterSheet() {
    final hafs = riwoya == "hafs";
    final count = hafs ? recitersHafs.length : recitersQaloun.length;

    return showRisalaSheet<void>(
      context: context,
      title: S.reciter,
      expand: count > 6,
      builder: (ctx) {
        if (count == 0) {
          return RStateView(
            icon: Icons.person_off_outlined,
            title: S.loadFailed,
          );
        }
        return ListView.separated(
          shrinkWrap: count <= 6,
          padding: const EdgeInsets.only(bottom: RSpace.xxl),
          itemCount: count,
          separatorBuilder: (_, __) => const RDivider(indent: 72),
          itemBuilder: (_, i) {
            final name = hafs
                ? recitersHafs[i].reciterName
                : recitersQaloun[i].reciterName;
            final selected = hafs
                ? recitersHafs[i].id == idOfReciterHafs
                : recitersQaloun[i].id == idOfReciterQaloun;
            return RRow(
              title: name,
              selected: selected,
              leading: OctagramBadge(
                label: '${i + 1}',
                size: 36,
                color: selected ? ctx.palette.accent : ctx.palette.line,
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                if (hafs) {
                  _selectHafsReciter(recitersHafs[i]);
                } else {
                  _selectQalounReciter(recitersQaloun[i]);
                }
              },
            );
          },
        );
      },
    );
  }

  Future<void> _selectHafsReciter(RecitersHafs value) async {
    if (value.id == idOfReciterHafs) return;
    if (_playbackKind != _PlaybackKind.none || _isPreparingMainPlayback) {
      await _stopPlayback();
    }
    if (!mounted) return;
    setState(() {
      selectedReciterHafs = value;
      urlOfReciterHafs = value.urlReciter;
      idOfReciterHafs = value.id;
      isDownloaded = false;
    });
    _audioService.clearTimingsCache();
    await sharedPref.setString("urlOfReciterHafs", value.urlReciter);
    await sharedPref.setInt("idOfReciter", value.id);
    await sharedPref.setInt("numOfReciter", value.number);
    if (mounted) await checkDownloaded();
  }

  Future<void> _selectQalounReciter(RecitersQaloun value) async {
    if (value.id == idOfReciterQaloun) return;
    if (_playbackKind != _PlaybackKind.none || _isPreparingMainPlayback) {
      await _stopPlayback();
    }
    if (!mounted) return;
    setState(() {
      selectedReciterQaloun = value;
      urlOfReciterQaloun = value.urlReciter;
      idOfReciterQaloun = value.id;
      isDownloaded = false;
    });
    await sharedPref.setString("urlOfReciterQaloun", value.urlReciter);
    await sharedPref.setString("idOfReciterQaloun", value.id);
    await sharedPref.setInt("numOfReciterQaloun", value.number);
    if (mounted) await checkDownloaded();
  }

  Future<void> _openTafsir(int verse) {
    return showRisalaSheet<void>(
      context: context,
      title: S.tafsir,
      subtitle: '${surahName ?? ''}  ${S.ayah(verse)}',
      // The tafsir sheet is informational, not an expandable drawer. Keeping
      // modal drag disabled avoids gesture-arena conflicts with its scroll view.
      enableDrag: false,
      builder: (ctx) => FutureBuilder<String?>(
        future: getTafsir(surahNumber, verse),
        builder: (ctx, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(RSpace.huge),
              child: RLoader(),
            );
          }
          final text = snapshot.data;
          if (snapshot.hasError || text == null || text.isEmpty) {
            return RStateView(
              icon: Icons.notes_rounded,
              title: S.noTafsir,
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              RSpace.gutter,
              RSpace.sm,
              RSpace.gutter,
              RSpace.xxxl,
            ),
            child: SelectableText(text, style: ctx.type.prose),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Previous / next surah
  // ---------------------------------------------------------------------

  String _nameOf(int number) {
    for (final s in _index) {
      if (s.number == number) return surahDisplayName(s);
    }
    return '$number';
  }

  void _goToSurah(int number) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => QuranView(surahNumber: number, x: 0),
      ),
    );
  }

  Widget _buildSurahNav() {
    final int? previous = surahNumber > 1 ? surahNumber - 1 : null;
    final int? next = surahNumber < 114 ? surahNumber + 1 : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.xxl,
        RSpace.gutter,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: previous == null
                ? const SizedBox.shrink()
                : _NavButton(
                    caption: S.previousSurah,
                    name: _nameOf(previous),
                    forward: false,
                    onTap: () => _goToSurah(previous),
                  ),
          ),
          const SizedBox(width: RSpace.md),
          Expanded(
            child: next == null
                ? const SizedBox.shrink()
                : _NavButton(
                    caption: S.nextSurah,
                    name: _nameOf(next),
                    forward: true,
                    onTap: () => _goToSurah(next),
                  ),
          ),
        ],
      ),
    );
  }


  Future<void> _handleMainPlayButton({required bool hafs}) async {
    final requestedRiwoya = hafs ? 'hafs' : 'qaloun';
    final requestedPlayer = hafs ? _audioService.player : _audioService2.player;

    final currentItem = quranAudioHandler.currentMediaItem;
    final currentExtras = currentItem?.extras ?? const <String, dynamic>{};
    final sameSurahIsActive =
        _readIntExtra(currentExtras, 'surahNumber') == surahNumber &&
            currentExtras['kind'] == 'surah' &&
            currentExtras['riwoya'] == requestedRiwoya;

    if (_isPreparingMainPlayback || sameSurahIsActive) {
      await _stopPlayback();
      return;
    }

    final requestId = ++_playRequestId;
    _cancelLoadingWatchdog();
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isAyahBusy = false;
    _isWordBusy = false;
    _isPreparingMainPlayback = true;

    if (mounted) {
      setState(() {
        isitplay = true;
        isloading = true;
        isPlayerPause = false;
        iconDataPause = Icons.pause_rounded;
        onOff = tr.turnOff;
        iconData = Icons.stop;
        highlightedVerse = null;
        highlightedWord = null;
        highlightedWordVerse = null;
      });
    }

    try {
      await _stopBothPlayersSafely();
      quranAudioHandler.clearQuranMediaItem();
      if (!mounted || requestId != _playRequestId) return;

      // تأكد من توفر اسم السورة قبل استخدامه في فحص الملف المحلي.
      if (surahName == null || surahName!.isEmpty) {
        await loadSurahName();
      }
      if (!mounted || requestId != _playRequestId) return;

      final requestedSurah = surahNumber;
      final requestedName = surahName ?? '';
      final requestedUrl = hafs ? urlOfReciterHafs : urlOfReciterQaloun;
      final requestedHafsId = idOfReciterHafs;
      final requestedQalounId = idOfReciterQaloun;

      String? requestedLocalPath;
      try {
        requestedLocalPath = hafs
            ? await _audioService.findDownloadedSurahPath(
                requestedSurah, requestedHafsId, requestedName)
            : await _audioService2.findDownloadedSurahPath(
                requestedSurah, requestedQalounId, requestedName);
      } catch (_) {
        requestedLocalPath = null;
      }
      final localFileAvailable = requestedLocalPath != null;

      if (!localFileAvailable) {
        requestedLocalPath = null;
        final internet = await _checkInternetSafely(
          hafs ? _audioService.checkInternet : _audioService2.checkInternet,
        );
        if (!mounted || requestId != _playRequestId) return;
        if (internet == false) {
          _finishPlayback(requestId);
          _showNoInternetSnackBar();
          return;
        }
        if (internet == null) {
          _finishPlayback(requestId);
          _showWeakInternetSnackBar();
          return;
        }
      }

      if (!mounted || requestId != _playRequestId) return;
      _publishQuranMediaItem(
        kind: _PlaybackKind.surah,
        narration: requestedRiwoya,
      );
      setState(() {
        _isPreparingMainPlayback = false;
        _activePlayer = requestedPlayer;
        _playbackKind = _PlaybackKind.surah;
        isitplay = true;
        isloading = true;
      });
      _startLoadingWatchdog(player: requestedPlayer, requestId: requestId);

      if (hafs) {
        unawaited(_runHafsPlayback(
          requestId,
          requestedSurah,
          requestedUrl,
          requestedLocalPath,
        ));
      } else {
        unawaited(_runQalounPlayback(
          requestId,
          requestedSurah,
          requestedUrl,
          requestedLocalPath,
        ));
      }
    } catch (_) {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  Future<void> _toggleMainPause(AudioPlayer player) async {
    if (!identical(player, _activePlayer) ||
        _playbackKind != _PlaybackKind.surah) {
      return;
    }
    final requestId = _playRequestId;
    try {
      if (isPlayerPause) {
        // play() may complete only when playback ends; do not await it in the UI callback.
        unawaited(_resumePlayer(player, requestId));
        if (!mounted || requestId != _playRequestId) return;
        setState(() {
          isPlayerPause = false;
          iconDataPause = Icons.pause_rounded;
        });
      } else {
        await player.pause();
        if (!mounted || requestId != _playRequestId) return;
        setState(() {
          isPlayerPause = true;
          iconDataPause = Icons.play_arrow;
          isloading = false;
        });
        _cancelLoadingWatchdog(requestId: requestId);
      }
    } catch (_) {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  Future<void> _resumePlayer(AudioPlayer player, int requestId) async {
    try {
      await player.play();
    } catch (_) {
      if (!mounted ||
          requestId != _playRequestId ||
          !identical(player, _activePlayer)) {
        return;
      }
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    }
  }

  Future<void> _playSelectedAyah({required bool hafs}) async {
    final selectedVerse = highlightedVerse;
    if (selectedVerse == null) return;

    final player = hafs ? _audioService.player : _audioService2.player;
    final selectedRiwoya = hafs ? 'hafs' : 'qaloun';
    final activeItem = quranAudioHandler.currentMediaItem;
    final activeExtras = activeItem?.extras ?? const <String, dynamic>{};
    final sameAyahIsActive =
        _readIntExtra(activeExtras, 'surahNumber') == surahNumber &&
            _readIntExtra(activeExtras, 'verseNumber') == selectedVerse &&
            activeExtras['kind'] == 'ayah' &&
            activeExtras['riwoya'] == selectedRiwoya;

    if (sameAyahIsActive) {
      await _stopPlayback();
      return;
    }
    if (_isAyahBusy) {
      await _stopPlayback();
      return;
    }

    _isAyahBusy = true;
    final requestId = ++_playRequestId;
    _cancelLoadingWatchdog();
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isPreparingMainPlayback = false;
    _isWordBusy = false;
    if (mounted) {
      setState(() {
        isitplay = false;
        isloading = true;
        isPlayerPause = false;
        iconData = Icons.play_arrow;
        onOff = tr.turnOn;
        positionsOfMusic = -30;
        sizeoficonOfMusic = 48;
      });
    }

    try {
      await _stopBothPlayersSafely();
      quranAudioHandler.clearQuranMediaItem();
      if (!mounted || requestId != _playRequestId) return;

      final internet = await _checkInternetSafely(
        hafs ? _audioService.checkInternet : _audioService2.checkInternet,
      );
      if (!mounted || requestId != _playRequestId) return;
      if (internet == false) {
        _finishPlayback(requestId);
        _showNoInternetSnackBar();
        return;
      }
      if (internet == null) {
        _finishPlayback(requestId);
        _showWeakInternetSnackBar();
        return;
      }

      if (hafs) {
        final timings = await _audioService
            .fetchAyahTimings(surahNumber, idOfReciterHafs)
            .timeout(_loadingTimeout);
        if (!mounted || requestId != _playRequestId) return;
        final matchingTimings =
            timings.where((item) => item.ayah == selectedVerse);
        if (matchingTimings.isEmpty) {
          throw StateError('No timing found for selected ayah.');
        }
        final timing = matchingTimings.first;
        _publishQuranMediaItem(
          kind: _PlaybackKind.ayah,
          narration: selectedRiwoya,
          verse: selectedVerse,
        );
        setState(() {
          _activePlayer = player;
          _playbackKind = _PlaybackKind.ayah;
          isloading = true;
          isPlayingHafsAyah = true;
          positionsOfMusic = -30;
          sizeoficonOfMusic = 48;
        });
        _startLoadingWatchdog(player: player, requestId: requestId);
        await _audioService.playAyah(urlOfReciterHafs, surahNumber, timing);
      } else {
        final timings = await _audioService2
            .fetchAyahTimings(surahNumber)
            .timeout(_loadingTimeout);
        if (!mounted || requestId != _playRequestId) return;
        final matchingTimings =
            timings.where((item) => item.ayah == selectedVerse);
        if (matchingTimings.isEmpty) {
          throw StateError('No timing found for selected ayah.');
        }
        final timing = matchingTimings.first;
        _publishQuranMediaItem(
          kind: _PlaybackKind.ayah,
          narration: selectedRiwoya,
          verse: selectedVerse,
        );
        setState(() {
          _activePlayer = player;
          _playbackKind = _PlaybackKind.ayah;
          isloading = true;
          isPlayingQalounAyah = true;
          positionsOfMusic = -30;
          sizeoficonOfMusic = 48;
        });
        _startLoadingWatchdog(player: player, requestId: requestId);
        await _audioService2.playAyah(surahNumber, timing);
      }

      // خدمة حفص قد تعود بعد بدء الصوت لا بعد انتهائه؛ اكتمال المشغل
      // نفسه هو المصدر الموثوق لإعادة ضبط الحالة في هذا الفرع.
      if (!hafs && mounted && requestId == _playRequestId) {
        _finishPlayback(requestId);
      }
    } on TimeoutException {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    } catch (_) {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    } finally {
      if (requestId == _playRequestId) _isAyahBusy = false;
    }
  }

  Future<void> _playSelectedWord() async {
    final verse = highlightedWordVerse;
    final word = highlightedWord;
    if (verse == null || word == null) return;
    final activeItem = quranAudioHandler.currentMediaItem;
    final activeExtras = activeItem?.extras ?? const <String, dynamic>{};
    final sameWordIsActive =
        _readIntExtra(activeExtras, 'surahNumber') == surahNumber &&
            _readIntExtra(activeExtras, 'verseNumber') == verse &&
            _readIntExtra(activeExtras, 'wordNumber') == word &&
            activeExtras['kind'] == 'word' &&
            activeExtras['riwoya'] == 'hafs';

    if (sameWordIsActive || _isWordBusy) {
      await _stopPlayback();
      return;
    }

    _isWordBusy = true;
    final requestId = ++_playRequestId;
    _cancelLoadingWatchdog();
    _activePlayer = null;
    _playbackKind = _PlaybackKind.none;
    _isPreparingMainPlayback = false;
    _isAyahBusy = false;
    if (mounted) setState(() => isloading = true);

    try {
      await _stopBothPlayersSafely();
      quranAudioHandler.clearQuranMediaItem();
      if (!mounted || requestId != _playRequestId) return;
      final internet = await _checkInternetSafely(_audioService.checkInternet);
      if (!mounted || requestId != _playRequestId) return;
      if (internet == false) {
        _finishPlayback(requestId);
        _showNoInternetSnackBar();
        return;
      }
      if (internet == null) {
        _finishPlayback(requestId);
        _showWeakInternetSnackBar();
        return;
      }

      _publishQuranMediaItem(
        kind: _PlaybackKind.word,
        narration: 'hafs',
        verse: verse,
        word: word,
      );
      setState(() {
        _activePlayer = _audioService.player;
        _playbackKind = _PlaybackKind.word;
        isitplay = false;
        isloading = true;
      });
      // لا تبدأ مؤقت التحميل هنا؛ خدمة تشغيل الكلمة قد تحتاج إلى جلب بيانات
      // أولية قبل أن يظهر حدث loading من المشغل. عند بدء تحميل المشغل نفسه،
      // سيبدأ المستمع مؤقت الحماية تلقائيًا.
      await _audioService.playWord(surahNumber, verse, word);
      if (mounted && requestId == _playRequestId) _finishPlayback(requestId);
    } on TimeoutException {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    } catch (_) {
      if (!mounted || requestId != _playRequestId) return;
      _finishPlayback(requestId);
      _showWeakInternetSnackBar();
    } finally {
      if (requestId == _playRequestId) _isWordBusy = false;
    }
  }

  Future<void> _downloadCurrentSurah() async {
    if (isDownloading || isDownloaded) return;
    if (surahName == null || surahName!.isEmpty) {
      _showGeneralSnackBar(S.loadFailed);
      return;
    }

    final requestedRiwoya = riwoya;
    final requestedSurah = surahNumber;
    final requestedName = surahName!;
    final requestedHafsId = idOfReciterHafs;
    final requestedQalounId = idOfReciterQaloun;
    final requestedHafsUrl = urlOfReciterHafs;
    final requestedQalounUrl = urlOfReciterQaloun;

    setState(() {
      isDownloading = true;
      downloadProgress = 0;
    });

    Object? result;
    try {
      if (requestedRiwoya == 'hafs') {
        result = await _audioService.downloadSurah(
          requestedHafsUrl,
          requestedSurah,
          requestedName,
          requestedHafsId.toString(),
          (progress) {
            if (mounted &&
                requestedRiwoya == riwoya &&
                requestedSurah == surahNumber &&
                requestedHafsId == idOfReciterHafs) {
              setState(
                  () => downloadProgress = progress.clamp(0.0, 1.0).toDouble());
            }
          },
        );
      } else {
        result = await _audioService2.downloadSurah(
          requestedQalounUrl,
          requestedSurah,
          requestedName,
          requestedQalounId,
          (progress) {
            if (mounted &&
                requestedRiwoya == riwoya &&
                requestedSurah == surahNumber &&
                requestedQalounId == idOfReciterQaloun) {
              setState(
                  () => downloadProgress = progress.clamp(0.0, 1.0).toDouble());
            }
          },
        );
      }
    } catch (_) {
      if (mounted) {
        _showGeneralSnackBar(S.downloadFailed);
      }
    } finally {
      if (mounted &&
          requestedRiwoya == riwoya &&
          requestedSurah == surahNumber &&
          (requestedRiwoya == 'hafs'
              ? requestedHafsId == idOfReciterHafs
              : requestedQalounId == idOfReciterQaloun)) {
        setState(() {
          isDownloading = false;
          isDownloaded = result != null;
          if (result != null) downloadProgress = 1;
        });
        if (result != null) {
          _showGeneralSnackBar(
            S.downloaded,
            icon: Icons.download_done_rounded,
          );
        }
      } else if (mounted) {
        setState(() => isDownloading = false);
      }
    }
  }

  Future<void> copySelectedVerse() async {
    final requestedVerse = highlightedVerse;
    if (requestedVerse == null) return;
    final requestedSurah = surahNumber;
    final requestedRiwoya = riwoya;

    try {
      final jsonString = await rootBundle.loadString(
        'assets/json/quran/$requestedRiwoya/surahs/$requestedSurah.json',
      );
      final List<dynamic> data = json.decode(jsonString) as List<dynamic>;
      Map<String, dynamic>? verseData;
      for (final item in data) {
        if (item is Map && item['verse_number'] == requestedVerse) {
          verseData = Map<String, dynamic>.from(item);
          break;
        }
      }
      if (verseData == null || verseData['content'] is! String) {
        if (mounted) _showGeneralSnackBar(S.loadFailed);
        return;
      }

      await Clipboard.setData(
          ClipboardData(text: verseData['content'] as String));
      if (!mounted) return;
      _showGeneralSnackBar(tr.copy, icon: Icons.copy_rounded);
    } catch (_) {
      if (mounted) _showGeneralSnackBar(S.loadFailed);
    }
  }
}

// ---------------------------------------------------------------------------
// Reader pieces
// ---------------------------------------------------------------------------

/// The surah heading, drawn like the illuminated cartouche of a printed
/// mushaf: revelation place on one side, verse count on the other.
class _SurahHeader extends StatelessWidget {
  const _SurahHeader({required this.surah, required this.fallbackName});

  final Surah? surah;
  final String fallbackName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final s = surah;
    final arabicUi = appLanguage == 'ar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        RSpace.xs,
        RSpace.gutter,
        RSpace.lg,
      ),
      child: CustomPaint(
        painter: _CartouchePainter(
          line: p.ornament,
          accent: p.accent,
          surface: p.surface,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RSpace.xxl,
            vertical: RSpace.md,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 62,
                child: Text(
                  s == null
                      ? ''
                      : (s.revelationType == 'Meccan'
                          ? S.meccan
                          : S.medinan),
                  textAlign: TextAlign.center,
                  style: t.caption,
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s?.name ?? fallbackName,
                        maxLines: 1,
                        textDirection: TextDirection.rtl,
                        style: t.display.copyWith(fontSize: 30, height: 1.5),
                      ),
                    ),
                    if (!arabicUi && s != null)
                      Text(
                        s.englishNameTranslation,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption,
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 62,
                child: Text(
                  s == null ? '' : S.ayahCount(s.numberOfAyahs),
                  textAlign: TextAlign.center,
                  style: t.caption,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartouchePainter extends CustomPainter {
  _CartouchePainter({
    required this.line,
    required this.accent,
    required this.surface,
  });

  final Color line;
  final Color accent;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(RRadius.md),
    );
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(5),
      const Radius.circular(RRadius.md - 4),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(outer, stroke..color = line..strokeWidth = 1.2);
    canvas.drawRRect(
      inner,
      stroke
        ..color = accent.withValues(alpha: 0.75)
        ..strokeWidth = 1,
    );

    // A star sits astride each end of the frame.
    for (final x in [0.0, size.width]) {
      final star = octagramPath(Offset(x, size.height / 2), 10);
      canvas.drawPath(star, Paint()..color = surface);
      canvas.drawPath(star, stroke..color = accent..strokeWidth = 1.2);
    }
  }

  @override
  bool shouldRepaint(_CartouchePainter old) =>
      old.line != line || old.accent != accent || old.surface != surface;
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            RSpace.lg,
            RSpace.sm + 2,
            RSpace.sm,
            RSpace.sm + 2,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The filled play/stop control. While audio is buffering a ring turns
/// around it, and it still works as Stop.
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.loading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: SizedBox.square(
          dimension: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (loading)
                SizedBox.square(
                  dimension: 52,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: p.accent,
                  ),
                ),
              Material(
                color: p.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(icon, color: p.onPrimary, size: 26),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = active ? p.accent : p.ink;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 28,
                child: loading
                    ? Padding(
                        padding: const EdgeInsets.all(4),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: p.accent,
                        ),
                      )
                    : Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: RSpace.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.caption.copyWith(
                  color: active ? p.accent : p.inkMuted,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.caption,
    required this.name,
    required this.forward,
    required this.onTap,
  });

  final String caption;
  final String name;
  final bool forward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    // Both icons mirror themselves in right-to-left layouts, so "forward"
    // always follows the reading direction.
    final IconData arrow =
        forward ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded;

    final text = Expanded(
      child: Column(
        crossAxisAlignment:
            forward ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(caption, style: t.caption),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.name.copyWith(fontSize: 18),
          ),
        ],
      ),
    );
    final icon = Icon(arrow, color: p.accent, size: 20);

    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RRadius.md),
        side: BorderSide(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RSpace.lg,
            vertical: RSpace.md,
          ),
          child: Row(
            children: forward
                ? [text, const SizedBox(width: RSpace.md), icon]
                : [icon, const SizedBox(width: RSpace.md), text],
          ),
        ),
      ),
    );
  }
}
