import 'package:flutter/material.dart';
import 'package:opfan/l10n/app_localizations.dart';
import 'package:opfan/shared/utils/theme.dart';

Widget getTestableWidget(
  Widget child, {
  Locale locale = const Locale('en', 'US'),
}) => MediaQuery(
  data: const MediaQueryData(),
  child: MaterialApp(
    home: child,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: appTheme,
  ),
);
