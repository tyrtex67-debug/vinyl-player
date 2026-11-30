import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player_controller.dart';

class SleepTimerController extends ChangeNotifier {
  SleepTimerController(this._player);

  final PlayerController _player;
  Timer? _timer;
  DateTime? _endsAt;
  bool _endOfTrack = false;

  Duration? get remaining {
    final endsAt = _endsAt;
    if (endsAt == null) return null;
    final diff = endsAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get isActive => _timer != null || _endOfTrack;
  bool get endOfTrack => _endOfTrack;

  void start(Duration duration) {
    cancel();
    _endsAt = DateTime.now().add(duration);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_endsAt != null && DateTime.now().isAfter(_endsAt!)) {
        _finish();
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void startEndOfTrack() {
    cancel();
    _endOfTrack = true;
    notifyListeners();
    // Остановка после окончания текущего трека.
    _timer = Timer(_player.duration - _player.position, _finish);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _endsAt = null;
    _endOfTrack = false;
    notifyListeners();
  }

  void _finish() {
    _timer?.cancel();
    _timer = null;
    _endsAt = null;
    _endOfTrack = false;
    _player.pause();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}