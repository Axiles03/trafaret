import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'strings_en.dart';
import 'strings_ru.dart';
import 'strings_tg.dart';

/// Lightweight, dependency-free localization.
///
/// Every user-facing string lives in the `strings_*.dart` tables, keyed by
/// identifier. Russian is the reference table; missing keys in other
/// languages fall back to Russian, then to the key itself.
class AppLocalizations {
  AppLocalizations(this.locale)
    : _table = _tables[locale.languageCode] ?? ruStrings;

  final Locale locale;
  final Map<String, String> _table;

  static const supportedLocales = [Locale('ru'), Locale('tg'), Locale('en')];

  static const Map<String, Map<String, String>> _tables = {
    'ru': ruStrings,
    'tg': tgStrings,
    'en': enStrings,
  };

  static const delegate = _AppLocalizationsDelegate();

  static const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    FallbackMaterialLocalizationsDelegate(),
    FallbackCupertinoLocalizationsDelegate(),
    GlobalWidgetsLocalizations.delegate,
  ];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      AppLocalizations(const Locale('ru'));

  /// Looks up [key], substituting `{name}` placeholders from [args].
  String t(String key, [Map<String, Object?> args = const {}]) {
    var s = _table[key] ?? ruStrings[key] ?? key;
    if (args.isNotEmpty) {
      args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
    }
    return s;
  }

  /// Every key of the reference table (used by tests).
  static Iterable<String> get keys => ruStrings.keys;
  static Map<String, String> tableFor(String code) => _tables[code] ?? const {};
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String tr(String key, [Map<String, Object?> args = const {}]) =>
      AppLocalizations.of(this).t(key, args);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations._tables.containsKey(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Flutter's Material localizations do not include Tajik; use Russian
/// system strings (dialogs, text selection, etc.) in that case.
Locale _materialLocale(Locale l) =>
    l.languageCode == 'tg' ? const Locale('ru') : l;

class FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations._tables.containsKey(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(_materialLocale(locale));

  @override
  bool shouldReload(FallbackMaterialLocalizationsDelegate old) => false;
}

class FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations._tables.containsKey(locale.languageCode);

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(_materialLocale(locale));

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}
