import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notes/delete_note.dart';
import 'l10n/es.dart';

class CuadernoApp extends ConsumerStatefulWidget {
  const CuadernoApp({super.key, this.router});

  final GoRouter? router;

  @override
  ConsumerState<CuadernoApp> createState() => _CuadernoAppState();
}

class _CuadernoAppState extends ConsumerState<CuadernoApp> {
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: Es.appName,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('es', 'VE')],
      localeResolutionCallback: (locale, supported) => const Locale('es'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        _SpanishAppFlowyLocalizationsDelegate(),
      ],
      routerConfig: _router,
    );
  }
}

/// AppFlowy solo trae español de Venezuela; la app usa `es`.
class _SpanishAppFlowyLocalizationsDelegate
    extends LocalizationsDelegate<AppFlowyEditorLocalizations> {
  const _SpanishAppFlowyLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'es' || locale.languageCode == 'en';

  @override
  Future<AppFlowyEditorLocalizations> load(Locale locale) {
    final resolved = locale.languageCode == 'es'
        ? const Locale('es', 'VE')
        : const Locale('en');
    return AppFlowyEditorLocalizations.delegate.load(resolved);
  }

  @override
  bool shouldReload(_SpanishAppFlowyLocalizationsDelegate old) => false;
}
