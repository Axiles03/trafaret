import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/l10n/app_localizations.dart';
import 'package:trafaret/models/color_preset.dart';
import 'package:trafaret/models/stencil_design.dart';
import 'package:trafaret/models/stencil_font.dart';
import 'package:trafaret/services/export_service.dart';
import 'package:trafaret/ui/editor/widgets/customize_panel.dart';

void main() {
  test('every language defines every key', () {
    final ref = AppLocalizations.keys.toSet();
    for (final code in ['tg', 'en']) {
      final table = AppLocalizations.tableFor(code).keys.toSet();
      expect(ref.difference(table), isEmpty, reason: 'missing in $code');
      expect(table.difference(ref), isEmpty, reason: 'extra in $code');
    }
  });

  test('dynamic keys exist', () {
    final keys = AppLocalizations.keys.toSet();
    final dynamicKeys = [
      for (final p in ColorPresets.all) 'preset_${p.id}',
      for (final f in StencilFont.values) 'font_${f.name}',
      for (final t in CustomizeTab.values) 'tab_${t.name}',
      for (final m in BackgroundMode.values) 'bg_${m.name}',
      for (final q in ExportQuality.values) 'quality_${q.name}',
      'designSaved',
      'designUpdated',
    ];
    for (final k in dynamicKeys) {
      expect(keys, contains(k));
    }
  });
}
