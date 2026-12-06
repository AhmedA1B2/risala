import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Owns the single Quran player for the lifetime of the app.
///
/// Keeping this player outside QuranView prevents navigation away from the
/// Mushaf screen from disposing an active background playback session.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  static QuranAudioHandler? _instance;

  static QuranAudioHandler get instance {
    final handler = _instance;
    if (handler == null) {
      throw StateError('QuranAudioHandler has not been initialized.');
    }
    return handler;
  }

  final AudioPlayer player = AudioPlayer();
  StreamSubscription<PlaybackEvent>? _playbackEventSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  QuranAudioHandler() {
    _instance = this;
    _playbackEventSubscription =
        player.playbackEventStream.listen((_) => _broadcastPlaybackState());
    _playerStateSubscription =
        player.playerStateStream.listen((_) => _broadcastPlaybackState());
  }

  MediaItem createMediaItem({
    required String id,
    required String title,
    required String artist,
  }) {
    return MediaItem(
      id: id,
      album: 'القرآن الكريم - رسالة',
      title: title,
      artist: artist,
    );
  }

  Future<void> setUrl(
    String url, {
    required String title,
    required String artist,
  }) async {
    final item = createMediaItem(id: url, title: title, artist: artist);
    await setSource(AudioSource.uri(Uri.parse(url), tag: item), item);
  }

  Future<void> setFilePath(
    String path, {
    required String title,
    required String artist,
  }) async {
    final item = createMediaItem(
      id: Uri.file(path).toString(),
      title: title,
      artist: artist,
    );
    await setSource(AudioSource.uri(Uri.file(path), tag: item), item);
  }

  Future<void> setSource(AudioSource source, MediaItem item) async {
    mediaItem.add(item);
    queue.add(<MediaItem>[item]);
    await player.setAudioSource(source);
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> stop() async {
    await player.stop();
  }

  void _broadcastPlaybackState() {
    final isPlaying = player.playing;
    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          isPlaying ? MediaControl.pause : MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const <int>[0, 1],
        systemActions: const <MediaAction>{MediaAction.seek},
        processingState: _mapProcessingState(player.processingState),
        playing: isPlaying,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: 0,
      ),
    );
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }
}
