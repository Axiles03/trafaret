import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'services/design_repository.dart';
import 'services/display_service.dart';
import 'services/export_service.dart';
import 'state/editor_controller.dart';
import 'state/gallery_controller.dart';
import 'state/settings_controller.dart';
import 'ui/editor/editor_screen.dart';

/// Root widget: wires services and controllers, then opens the editor.
class TrafaretApp extends StatelessWidget {
  const TrafaretApp({
    super.key,
    required this.prefs,
    this.exportService,
    this.displayService,
  });

  final SharedPreferences prefs;
  final ExportService? exportService;
  final DisplayService? displayService;

  @override
  Widget build(BuildContext context) {
    final repo = DesignRepository(prefs);
    return MultiProvider(
      providers: [
        Provider<DesignRepository>.value(value: repo),
        Provider<ExportService>(
          create: (_) => exportService ?? ExportService(),
        ),
        Provider<DisplayService>(
          create: (_) => displayService ?? DisplayService(),
        ),
        ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
        ChangeNotifierProvider(create: (_) => EditorController(repo)),
        ChangeNotifierProvider(create: (_) => GalleryController(repo)),
      ],
      child: Builder(
        builder: (context) {
          final locale = context.select<SettingsController, Locale>(
            (s) => s.locale,
          );
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (ctx) => ctx.tr('appName'),
            theme: AppTheme.light(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const EditorScreen(),
          );
        },
      ),
    );
  }
}
