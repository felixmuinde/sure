import 'package:flutter/material.dart';
import 'package:sure_mobile/l10n/app_localizations.dart';
import 'package:sure_mobile/theme/sure_theme.dart';

Widget localizedApp({
  required Widget home,
  List<NavigatorObserver> navigatorObservers = const [],
}) {
  return MaterialApp(
    theme: SureTheme.light,
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    navigatorObservers: navigatorObservers,
    home: home,
  );
}
