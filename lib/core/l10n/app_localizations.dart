import 'package:flutter/material.dart';
import 'app_en.dart';
import 'app_id.dart';

// ============================================================
// ThermoWatch - AppLocalizations
// Access via: context.tr('key') or AppLocalizations.of(context).t('key')
// ============================================================

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('id'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  Map<String, String> get _strings =>
      locale.languageCode == 'id' ? appId : appEn;

  /// Translate a key. Falls back to the key itself if not found.
  String t(String key) => _strings[key] ?? key;

  /// Translate with a count replacement ({count} placeholder)
  String tCount(String key, int count) {
    final str = _strings[key] ?? key;
    return str.replaceAll('{count}', '$count');
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'id'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Extension for quick access
extension LocalizationContext on BuildContext {
  AppLocalizations get loc => AppLocalizations.of(this);
  String tr(String key) => AppLocalizations.of(this).t(key);
  String trCount(String key, int count) =>
      AppLocalizations.of(this).tCount(key, count);
}
