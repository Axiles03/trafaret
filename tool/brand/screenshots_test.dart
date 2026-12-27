// Renders Google Play phone screenshots (1080x1920) of the real app screens.
// Run: flutter test tool/brand/screenshots_test.dart
// Note: the UI font is substituted with Arial (macOS) because the test engine
// has no system fonts; real devices use Roboto. Replace with device
// screenshots any time.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trafaret/app.dart';
import 'package:trafaret/models/color_preset.dart';
import 'package:trafaret/models/stencil_design.dart';
import 'package:trafaret/models/stencil_font.dart';
import 'package:trafaret/state/editor_controller.dart';
import 'package:trafaret/state/gallery_controller.dart';
import 'package:trafaret/ui/editor/editor_screen.dart';

import '../../test/test_fonts.dart';

const _out = 'store/screenshots';

ByteData _f(String p) => ByteData.sublistView(File(p).readAsBytesSync());

Future<void> _uiFonts() async {
  const arial = '/System/Library/Fonts/Supplemental/Arial.ttf';
  const arialBold = '/System/Library/Fonts/Supplemental/Arial Bold.ttf';
  for (final fam in ['Roboto', 'FlutterTest']) {
    await (FontLoader(fam)
          ..addFont(Future.value(_f(arial)))
          ..addFont(Future.value(_f(arialBold))))
        .load();
  }
  final root =
      Platform.environment['FLUTTER_ROOT'] ?? '/opt/homebrew/share/flutter';
  await (FontLoader('MaterialIcons')..addFont(
        Future.value(
          _f(
            '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ),
        ),
      ))
      .load();
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
    final img = await layer.toImage(Offset.zero & t.view.physicalSize);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png').writeAsBytesSync(b!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('play screenshots', (t) async {
    await t.runAsync(() async {
      await loadStencilFonts();
      await _uiFonts();
    });
    Directory(_out).createSync(recursive: true);
    t.view.physicalSize = const Size(1080, 1920);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );

    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      TrafaretApp(prefs: await SharedPreferences.getInstance()),
    );
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(EditorScreen));
    final editor = Provider.of<EditorController>(ctx, listen: false);
    final gallery = Provider.of<GalleryController>(ctx, listen: false);

    // 1. Editor, default neon "8".
    await _shot(t, '01_editor');

    // 2. Full screen, stretched "8" (controls hidden).
    await t.tap(find.byKey(const ValueKey('fullscreen-button')));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    await _shot(t, '02_fullscreen_8');
    Navigator.of(t.element(find.byKey(const ValueKey('fullscreen-stencil'))))
        .pop();
    await t.pumpAndSettle();

    // 3. Another style: red "15", sport font, on white.
    editor.load(
      StencilDesign.fromPreset(ColorPresets.classicRed)
          .copyWith(number: '15', font: StencilFont.sport),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('fullscreen-button')));
    await t.pumpAndSettle();
    await _shot(t, '03_fullscreen_15_controls');
    Navigator.of(t.element(find.byKey(const ValueKey('fullscreen-stencil'))))
        .pop();
    await t.pumpAndSettle();

    // 4. Editor with gold digital style and glow.
    editor.load(
      StencilDesign.fromPreset(ColorPresets.gold).copyWith(
        number: '7',
        font: StencilFont.digital,
        glowEnabled: true,
        glowIntensity: 0.8,
        glowRadius: 0.5,
      ),
    );
    await t.pumpAndSettle();
    await _shot(t, '04_editor_digital');

    // 5. My designs.
    for (final (p, n, f) in [
      (ColorPresets.neonGreen, '8', StencilFont.classic),
      (ColorPresets.classicRed, '15', StencilFont.sport),
      (ColorPresets.gold, '7', StencilFont.digital),
      (ColorPresets.cyan, '105', StencilFont.condensed),
      (ColorPresets.purpleNeon, '3', StencilFont.futuristic),
      (ColorPresets.whiteClassic, '24', StencilFont.square),
    ]) {
      editor.load(StencilDesign.fromPreset(p).copyWith(number: n, font: f));
      await editor.save(name: n);
    }
    gallery.refresh();
    await t.tap(find.byTooltip('Мои дизайны'));
    await t.pumpAndSettle();
    await _shot(t, '05_my_designs');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
  });
}
