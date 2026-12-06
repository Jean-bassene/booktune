import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import 'logging_service.dart';

/// Moteur audio unique de BookTune.
///
/// Cette classe est initialisée via [AudioService.init] dans `main.dart`.
/// C'est ce qui démarre le service Android de premier plan (MediaSession),
/// indispensable pour que la lecture continue lorsque l'écran est éteint ou
/// que l'application passe en arrière-plan (problème connu sur Honor/Huawei).
class BookTuneAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _bookPlayer = AudioPlayer();
  final AudioPlayer _ambientPlayer = AudioPlayer();

  bool _ambientLoaded = false;
  double _audiobookVolume = 1.0;
  double _ambientVolume = 0.3;

  StreamSubscription<AudioInterruptionEvent>? _interruptionSubscription;
  StreamSubscription<void>? _becomingNoisySubscription;

  /// Vrai si la lecture était en cours avant une interruption (appel, etc.).
  bool _wasPlayingBeforeInterruption = false;

  /// Callbacks branchés par PlayerProvider pour la navigation de chapitres.
  Future<void> Function()? onNext;
  Future<void> Function()? onPrevious;

  BookTuneAudioHandler() {
    _init();
  }

  void _init() {
    // Synchronise l'état du lecteur avec AudioService (notification + verrou
    // d'écran + boutons Bluetooth/casque). On écoute les DEUX lecteurs : si
    // l'utilisateur ne joue que l'ambiance, l'état doit quand même être publié
    // (sinon le service de premier plan ne démarre pas).
    _bookPlayer.playbackEventStream.listen((_) => _emitState());
    _ambientPlayer.playbackEventStream.listen((_) => _emitState());

    _bookPlayer.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        LoggingService.i('Piste terminée');
      }
    });

    _configureAudioSession();
  }

  void _emitState() {
    playbackState.add(_transformEvent());
  }

  /// Gère le focus audio : appel entrant, autre app musicale, débranchement
  /// du casque, etc.
  Future<void> _configureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      _interruptionSubscription =
          session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _bookPlayer.setVolume(_audiobookVolume * 0.3);
              _ambientPlayer.setVolume(_ambientVolume * 0.3);
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              _wasPlayingBeforeInterruption = _bookPlayer.playing;
              pause();
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              _bookPlayer.setVolume(_audiobookVolume);
              _ambientPlayer.setVolume(_ambientVolume);
              break;
            case AudioInterruptionType.pause:
              // On ne reprend que si l'utilisateur n'avait pas mis en pause
              // lui-même avant l'interruption.
              if (_wasPlayingBeforeInterruption) play();
              _wasPlayingBeforeInterruption = false;
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      });

      _becomingNoisySubscription =
          session.becomingNoisyEventStream.listen((_) => pause());
    } catch (e) {
      LoggingService.e('Erreur configuration AudioSession', e);
    }
  }

  /// Transforme les événements de just_audio en état lisible par AudioService.
  PlaybackState _transformEvent() {
    final playing = _bookPlayer.playing || _ambientPlayer.playing;
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_bookPlayer.processingState]!,
      playing: playing,
      updatePosition: _bookPlayer.position,
      bufferedPosition: _bookPlayer.bufferedPosition,
      speed: _bookPlayer.speed,
      queueIndex: _bookPlayer.playbackEvent.currentIndex,
    );
  }

  @override
  Future<void> play() async {
    // Ne PAS attendre la fin de la lecture : le Future de just_audio ne se
    // termine qu'à l'arrêt/pause.
    if (_bookPlayer.audioSource != null) {
      unawaited(_bookPlayer.play());
    }
    if (_ambientLoaded) {
      unawaited(_ambientPlayer.play());
    }
  }

  @override
  Future<void> pause() async {
    await _bookPlayer.pause();
    await _ambientPlayer.pause();
  }

  @override
  Future<void> stop() async {
    await _bookPlayer.stop();
    await _ambientPlayer.stop();
    _ambientLoaded = false;
    super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _bookPlayer.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    await onNext?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    await onPrevious?.call();
  }

  /// Charge un fichier audio (local ou réseau). Le média est publié auprès
  /// d'AudioService pour alimenter la notification et le verrou d'écran.
  Future<void> loadAudiobook(
    String path, {
    bool isNetwork = false,
    String? title,
    String? artist,
    String? album,
    Uri? artUri,
  }) async {
    LoggingService.i('Chargement audio: $path (réseau: $isNetwork)');

    await _bookPlayer.stop();

    if (isNetwork) {
      await _bookPlayer.setUrl(path);
    } else {
      await _bookPlayer.setFilePath(path);
    }

    await _bookPlayer.setVolume(_audiobookVolume);

    mediaItem.add(
      MediaItem(
        id: path,
        title: title ?? path.split(RegExp(r'[/\\]')).last,
        artist: artist,
        album: album,
        artUri: artUri,
      ),
    );

    LoggingService.i('Audio chargé: ${title ?? path}');
  }

  /// Charge une musique d'ambiance (asset ou fichier local) et la boucle.
  Future<void> loadAmbientMusic(String filePath) async {
    await _ambientPlayer.stop();

    if (filePath.startsWith('assets/')) {
      await _ambientPlayer.setAsset(filePath);
    } else {
      await _ambientPlayer.setFilePath(filePath);
    }

    await _ambientPlayer.setLoopMode(LoopMode.one);
    await _ambientPlayer.setVolume(_ambientVolume);
    _ambientLoaded = true;

    if (_bookPlayer.playing) {
      unawaited(_ambientPlayer.play());
    }
  }

  Future<void> stopAmbient() async {
    await _ambientPlayer.stop();
    _ambientLoaded = false;
  }

  Future<void> setAudiobookVolume(double volume) async {
    _audiobookVolume = volume.clamp(0.0, 1.0);
    await _bookPlayer.setVolume(_audiobookVolume);
  }

  Future<void> setAmbientVolume(double volume) async {
    _ambientVolume = volume.clamp(0.0, 1.0);
    await _ambientPlayer.setVolume(_ambientVolume);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _bookPlayer.setSpeed(speed.clamp(0.5, 2.0));
  }

  Future<void> skipForward(int seconds) async {
    final duration = _bookPlayer.duration;
    final target = _bookPlayer.position + Duration(seconds: seconds);
    if (duration == null || target < duration) {
      await _bookPlayer.seek(target);
    }
  }

  Future<void> skipBackward(int seconds) async {
    final target = _bookPlayer.position - Duration(seconds: seconds);
    await _bookPlayer.seek(target.isNegative ? Duration.zero : target);
  }

  // === Streams consommés par PlayerProvider ===

  Stream<Duration> get positionStream => _bookPlayer.positionStream;
  Stream<Duration?> get durationStream => _bookPlayer.durationStream;
  Stream<PlayerState> get playerStateStream => _bookPlayer.playerStateStream;
  Stream<bool> get playbackCompletedStream => _bookPlayer.processingStateStream
      .map((state) => state == ProcessingState.completed);

  bool get isPlaying => _bookPlayer.playing;
  Duration get position => _bookPlayer.position;
  Duration? get duration => _bookPlayer.duration;

  /// L'utilisateur a retiré l'app des récents : on conserve la lecture.
  /// Le service de premier plan et la MediaSession continuent de tourner.
  @override
  Future<void> onTaskRemoved() async {
    LoggingService.i('App retirée des récents : lecture maintenue');
  }

  /// Libère explicitement les lecteurs (appelé uniquement à l'arrêt complet).
  Future<void> disposePlayers() async {
    await _interruptionSubscription?.cancel();
    await _becomingNoisySubscription?.cancel();
    await _bookPlayer.dispose();
    await _ambientPlayer.dispose();
  }
}
