import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Owns the single Quran player for the lifetime of the app.
///
/// Both Hafs and Qalun use this player. The same handler publishes the media
/// session to Android, iOS, the lock screen, headphones and the in-app reader.
class QuranAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  static const String playbackErrorEvent = 'quranPlaybackError';
  final AudioPlayer player = AudioPlayer();

  MediaItem? _currentMediaItem;
  bool _hasStartedCurrentItem = false;

  MediaItem? get currentMediaItem => _currentMediaItem;
  bool get hasStartedCurrentItem => _hasStartedCurrentItem;

  QuranAudioHandler() {
    player.playerStateStream.listen(
      (state) {
        if (state.playing) _hasStartedCurrentItem = true;
        _broadcastPlaybackState();
        if (state.processingState == ProcessingState.completed) {
          clearQuranMediaItem();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _broadcastPlaybackState(hasError: true);
        clearQuranMediaItem();
      },
    );

    // In just_audio 0.10.x source and playback failures are emitted on
    // errorStream (not playerStateStream). Clear stale media controls even
    // when no Quran page is currently mounted.
    player.errorStream.listen((error) {
      customEvent.add(playbackErrorEvent);
      _broadcastPlaybackState(hasError: true);
      clearQuranMediaItem();
    });

    player.durationStream.listen((duration) {
      final current = _currentMediaItem;
      if (current == null || duration == null || current.duration == duration) {
        return;
      }
      final updated = current.copyWith(duration: duration);
      _currentMediaItem = updated;
      mediaItem.add(updated);
      queue.add([updated]);
    });

    _broadcastPlaybackState();
  }

  static MediaItem createQuranMediaItem({
    required int surahNumber,
    required String riwoya,
    required String kind,
    required String title,
    required String album,
    required String artist,
    int? verseNumber,
    int? wordNumber,
  }) {
    return MediaItem(
      id: 'risala-quran:$riwoya:$surahNumber:$kind:${verseNumber ?? 0}:${wordNumber ?? 0}',
      title: title,
      album: album,
      artist: artist,
      extras: <String, dynamic>{
        'surahNumber': surahNumber,
        'riwoya': riwoya,
        'kind': kind,
        if (verseNumber != null) 'verseNumber': verseNumber,
        if (wordNumber != null) 'wordNumber': wordNumber,
      },
    );
  }

  void setQuranMediaItem(MediaItem item) {
    _hasStartedCurrentItem = false;
    _currentMediaItem = item;
    mediaItem.add(item);
    queue.add([item]);
    _broadcastPlaybackState();
  }

  void clearQuranMediaItem() {
    _hasStartedCurrentItem = false;
    _currentMediaItem = null;
    mediaItem.add(null);
    queue.add([]);
    _broadcastPlaybackState();
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  void _broadcastPlaybackState({bool hasError = false}) {
    final playing = player.playing;
    final hasItem = _currentMediaItem != null;
    final processing = player.processingState;
    final mappedProcessing = !hasItem && processing == ProcessingState.completed
        ? AudioProcessingState.idle
        : hasItem && processing == ProcessingState.idle
            ? AudioProcessingState.loading
            : _mapProcessingState(processing);

    playbackState.add(
      PlaybackState(
        controls: !hasItem
            ? const []
            : [
                if (playing) MediaControl.pause else MediaControl.play,
                MediaControl.stop,
              ],
        androidCompactActionIndices: hasItem ? const [0, 1] : const [],
        systemActions: hasItem ? const {MediaAction.seek} : const {},
        processingState: hasError
            ? AudioProcessingState.error
            : mappedProcessing,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
      ),
    );
  }

  @override
  Future<void> play() async {
    if (_currentMediaItem == null) return;
    await player.play();
  }

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> stop() async {
    await player.stop();
    clearQuranMediaItem();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await player.seek(position);
    _broadcastPlaybackState();
  }

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);
}
