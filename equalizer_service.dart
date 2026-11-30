import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EqualizerService extends ChangeNotifier {
  static const List<int> frequencies = [60, 230, 910, 3600, 14000];
  static const String _key = 'equalizer_gains';

  final List<double> _gains = [0, 0, 0, 0, 0];
  bool _enabled = true;
  SharedPreferences? _prefs;

  List<double> get gains => List.unmodifiable(_gains);
  bool get enabled => _enabled;

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getStringList(_key);
    if (raw != null && raw.length == _gains.length) {
      for (var i = 0; i < _gains.length; i++) {
        _gains[i] = double.tryParse(raw[i]) ?? 0;
      }
    }
    _enabled = _prefs!.getBool('equalizer_enabled') ?? true;
    notifyListeners();
  }

  void setEnabled(bool value) {
    _enabled = value;
    _persist();
    notifyListeners();
  }

  void setGain(int band, double db) {
    _gains[band] = db.clamp(-12.0, 12.0);
    _persist();
    notifyListeners();
  }

  void applyPreset(String name) {
    final preset = _presets[name];
    if (preset == null) return;
    for (var i = 0; i < _gains.length; i++) {
      _gains[i] = preset[i];
    }
    _persist();
    notifyListeners();
  }

  void reset() => applyPreset('Плоский');

  static const Map<String, List<double>> _presets = {
    'Плоский': [0, 0, 0, 0, 0],
    'Бас': [6, 4, 0, -1, -2],
    'Рок': [4, 2, -1, 2, 4],
    'Поп': [-1, 2, 4, 2, -1],
    'Классика': [3, 2, 0, 2, 3],
    'Вокал': [-2, 0, 3, 3, 1],
    'Электроника': [5, 3, 0, 2, 4],
  };

  static List<String> get presetNames => _presets.keys.toList();

  void _persist() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setStringList(_key, _gains.map((g) => g.toString()).toList());
    prefs.setBool('equalizer_enabled', _enabled);
  }
}