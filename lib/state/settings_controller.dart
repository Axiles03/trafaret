import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/export_service.dart';

/// App-wide preferences persisted with SharedPreferences.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _localeCode = _prefs.getString(_kLocale) ?? 'ru';
    _haptics = _prefs.getBool(_kHaptics) ?? true;
    _stretch = _prefs.getBool(_kStretch) ?? true;
    _quality = ExportQuality.fromName(_prefs.getString(_kQuality));
    _recent = (_prefs.getStringList(_kRecent) ?? const [])
        .map((s) => int.tryParse(s))
        .whereType<int>()
        .map(Color.new)
        .toList();
  }

  static const _kLocale = 'locale';
  static const _kHaptics = 'haptics';
  static const _kQuality = 'export_quality';
  static const _kRecent = 'recent_colors';
  static const _kStretch = 'fullscreen_stretch';
  static const maxRecent = 12;

  static const supportedLocales = ['ru', 'tg', 'en'];

  final SharedPreferences _prefs;

  late String _localeCode;
  late bool _haptics;
  late bool _stretch;
  late ExportQuality _quality;
  late List<Color> _recent;

  Locale get locale => Locale(_localeCode);
  String get localeCode => _localeCode;
  bool get haptics => _haptics;

  /// Full-screen display stretches digits to fill the screen.
  bool get fullscreenStretch => _stretch;

  void setFullscreenStretch(bool v) {
    _stretch = v;
    _prefs.setBool(_kStretch, v);
    notifyListeners();
  }

  ExportQuality get exportQuality => _quality;
  List<Color> get recentColors => List.unmodifiable(_recent);

  void setLocale(String code) {
    if (!supportedLocales.contains(code) || code == _localeCode) return;
    _localeCode = code;
    _prefs.setString(_kLocale, code);
    notifyListeners();
  }

  void setHaptics(bool v) {
    _haptics = v;
    _prefs.setBool(_kHaptics, v);
    notifyListeners();
  }

  void setExportQuality(ExportQuality q) {
    _quality = q;
    _prefs.setString(_kQuality, q.name);
    notifyListeners();
  }

  /// Adds [c] to the front of the recently-used list (deduplicated).
  void addRecentColor(Color c) {
    final argb = c.toARGB32();
    _recent.removeWhere((e) => e.toARGB32() == argb);
    _recent.insert(0, Color(argb));
    if (_recent.length > maxRecent) _recent = _recent.sublist(0, maxRecent);
    _prefs.setStringList(
      _kRecent,
      _recent.map((e) => e.toARGB32().toString()).toList(),
    );
    notifyListeners();
  }
}
