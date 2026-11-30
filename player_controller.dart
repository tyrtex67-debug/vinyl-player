import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'track_model.dart';

enum RepeatMode { off, one, all }

class PlayerController extends ChangeNotifier {
  PlayerController() {
    _positionSub = _player.positionStream.listen((p) {
      _position = p;
      notifyListeners();
    });
    _durationSub = _player.durationStream.listen((d) {
      _duration = d ?? Duration.zero;
      notifyListeners();
    });
    _stateSub = _player.playerStateStream.listen((s) {
      _playing = s.playing;
      _processingState = s.processingState;
      notifyListeners();
      if (s.processingState == ProcessingState.completed) {
        _onCompleted();
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _stateSub;

  Track? _current;
  List<Track> _queue = [];
  int _index = 0;
  bool _playing = false;
  bool _shuffle = false;
  RepeatMode _repeat = RepeatMode.off;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  ProcessingState _processingState = ProcessingState.idle;
  bool _disposed = false;

  Track? get current => _current;
  List<Track> get queue => List.unmodifiable(_queue);
  int get index => _index;
  bool get isPlaying => _playing;
  bool get shuffle => _shuffle;
  RepeatMode get repeat => _repeat;
  Duration get position => _position;
  Duration get duration => _duration;
  ProcessingState get processingState => _processingState;
  bool get hasTrack => _current != null;
  bool get hasNext => _queue.isNotEmpty && (_repeat == RepeatMode.all || _index < _queue.length - 1 || _shuffle);
  bool get hasPrevious => _queue.isNotEmpty && (_repeat == RepeatMode.all || _index > 0 || _shuffle);

  Future<void> playTrack(Track track, {List<Track>? queue}) async {
    _queue = queue ?? [track];
    _index = _queue.indexWhere((t) => t.id == track.id);
    if (_index < 0) {
      _queue = [track, ..._queue];
      _index = 0;
    }
    await _loadCurrent(autoPlay: true);
  }

  Future<void> setQueue(List<Track> tracks, {int startIndex = 0, bool autoPlay = true}) async {
    if (tracks.isEmpty) return;
    _queue = List.of(tracks);
    _index = startIndex.clamp(0, tracks.length - 1);
    await _loadCurrent(autoPlay: autoPlay);
  }

  Future<void> _loadCurrent({bool autoPlay = true}) async {
    if (_queue.isEmpty) return;
    _current = _queue[_index];
    _position = Duration.zero;
    _safeNotify();
    try {
      if (_current!.source == TrackSource.local && _current!.path != null) {
        await _player.setAudioSource(AudioSource.file(_current!.path!));
      } else if (_current!.url != null) {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(_current!.url!)));
      } else {
        return;
      }
      if (autoPlay) await _player.play();
    } catch (_) {}
  }

  Future<void> togglePlay() async {
    if (_playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> play() => _player.play();
  Future<void> pause() => _player.pause();
  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> next() async {
    if (_queue.isEmpty) return;
    if (_repeat == RepeatMode.one) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    if (_shuffle && _queue.length > 1) {
      int nextIndex;
      final random = Random();
      do {
        nextIndex = random.nextInt(_queue.length);
      } while (nextIndex == _index);
      _index = nextIndex;
    } else if (_index < _queue.length - 1) {
      _index++;
    } else if (_repeat == RepeatMode.all) {
      _index = 0;
    } else {
      return;
    }
    await _loadCurrent(autoPlay: true);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_repeat == RepeatMode.one) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    if (_shuffle && _queue.length > 1) {
      final random = Random();
      int prevIndex;
      do {
        prevIndex = random.nextInt(_queue.length);
      } while (prevIndex == _index);
      _index = prevIndex;
    } else if (_index > 0) {
      _index--;
    } else if (_repeat == RepeatMode.all) {
      _index = _queue.length - 1;
    } else {
      await _player.seek(Duration.zero);
      return;
    }
    await _loadCurrent(autoPlay: true);
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    _safeNotify();
  }

  void cycleRepeat() {
    _repeat = switch (_repeat) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    _safeNotify();
  }

  void _onCompleted() {
    if (_repeat == RepeatMode.one) {
      _player.seek(Duration.zero);
      _player.play();
    } else {
      next();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _positionSub?.cancel();
    _durationSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}

class PlayerScope extends InheritedNotifier<PlayerController> {
  final PlayerController controller;

  const PlayerScope({
    super.key,
    required this.controller,
    required super.child,
  }) : super(notifier: controller);

  static PlayerController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PlayerScope>();
    assert(scope != null, 'PlayerScope не найден в дереве');
    return scope!.controller;
  }
}