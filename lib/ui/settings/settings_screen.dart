import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../services/export_service.dart';
import '../../state/editor_controller.dart';
import '../../state/settings_controller.dart';
import '../common/app_logo.dart';
import '../common/toast.dart';
import '../common/widgets.dart';

/// Shown in Settings; keep in sync with `version` in pubspec.yaml.
const appVersion = '1.0.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languageNames = {
    'ru': 'Русский',
    'tg': 'Тоҷикӣ',
    'en': 'English',
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text(l.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SectionCard(
            title: l.t('language'),
            child: SegmentedPills<String>(
              values: SettingsController.supportedLocales,
              selected: s.localeCode,
              labelOf: (c) => _languageNames[c]!,
              onChanged: s.setLocale,
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('defaultQuality'),
            child: SegmentedPills<ExportQuality>(
              values: ExportQuality.values,
              selected: s.exportQuality,
              labelOf: (q) => l.t('quality_${q.name}'),
              onChanged: s.setExportQuality,
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  title: Text(
                    l.t('haptics'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  value: s.haptics,
                  onChanged: s.setHaptics,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(
                    l.t('newDesign'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l.t('newDesignSub')),
                  trailing: const Icon(Icons.add_rounded),
                  onTap: () {
                    context.read<EditorController>().newDesign();
                    Navigator.pop(context);
                    AppToast.show(
                      context,
                      l.t('newDesignStarted'),
                      kind: ToastKind.info,
                    );
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  title: Text(
                    l.t('licenses'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: l.t('appName'),
                    applicationVersion: appVersion,
                    applicationIcon: const Padding(
                      padding: EdgeInsets.all(8),
                      child: AppLogo(size: 56),
                    ),
                    applicationLegalese: '© ${DateTime.now().year} TojikSoft',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('about'),
            child: Column(
              children: [
                const AppLogo(size: 72),
                const SizedBox(height: 12),
                Text(
                  l.t('appName'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l.t('version')} $appVersion · ${l.t('offlineNote')}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 16),
                TojikSoftCredit(label: l.t('madeWith')),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
