import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trafaret/app.dart';
import 'package:trafaret/models/color_preset.dart';
import 'package:flutter/services.dart';
import 'package:trafaret/state/settings_controller.dart';
import 'package:trafaret/ui/display/fullscreen_display.dart';
import 'package:trafaret/services/design_repository.dart';
import 'package:trafaret/state/editor_controller.dart';
import 'package:trafaret/state/gallery_controller.dart';
import 'package:trafaret/ui/editor/editor_screen.dart';
import 'package:trafaret/ui/editor/widgets/preset_strip.dart';
import 'package:trafaret/ui/gallery/gallery_screen.dart';

import 'test_fonts.dart';

Future<SharedPreferences> _prefs([Map<String, Object> v = const {}]) async {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

Future<void> _pumpApp(WidgetTester tester, SharedPreferences prefs) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(TrafaretApp(prefs: prefs));
  await tester.pumpAndSettle();
}

EditorController _editor(WidgetTester t) => Provider.of<EditorController>(
  t.element(find.byType(EditorScreen)),
  listen: false,
);

void main() {
  setUpAll(loadStencilFonts);

  testWidgets('opens directly into the editor in Russian', (tester) async {
    await _pumpApp(tester, await _prefs());
    expect(find.byType(EditorScreen), findsOneWidget);
    expect(find.text('Трафарет'), findsOneWidget);
    expect(find.text('Номер'), findsOneWidget);
    expect(find.byKey(const ValueKey('fullscreen-button')), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a preset swatch changes both colors', (tester) async {
    await _pumpApp(tester, await _prefs());
    final swatch = find.byWidgetPredicate(
      (w) => w is PresetSwatch && w.preset.id == ColorPresets.gold.id,
    );
    await tester.ensureVisible(swatch);
    await tester.pumpAndSettle();
    await tester.tap(swatch);
    await tester.pumpAndSettle();
    final d = _editor(tester).design;
    expect(d.digitColor, ColorPresets.gold.digit);
    expect(d.backgroundColor, ColorPresets.gold.background);
    expect(d.presetId, 'gold');
  });

  testWidgets('steppers and quick picks change the number', (tester) async {
    await _pumpApp(tester, await _prefs());
    expect(_editor(tester).design.number, '8');
    await tester.tap(find.bySemanticsLabel('+1'));
    await tester.pumpAndSettle();
    expect(_editor(tester).design.number, '9');
    await tester.tap(find.bySemanticsLabel('-1'));
    await tester.tap(find.bySemanticsLabel('-1'));
    await tester.pumpAndSettle();
    expect(_editor(tester).design.number, '7');
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(_editor(tester).design.number, '3');
  });

  testWidgets('number field accepts digits only', (tester) async {
    await _pumpApp(tester, await _prefs());
    final field = find.descendant(
      of: find.byKey(const ValueKey('number')),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, '105');
    await tester.pump();
    expect(_editor(tester).design.number, '105');
    await tester.enterText(field, 'ab');
    await tester.pump();
    expect(_editor(tester).design.number, '105');
    await tester.enterText(field, '123456');
    await tester.pump();
    expect(_editor(tester).design.number.length, lessThanOrEqualTo(4));
  });

  testWidgets('tapping the preview opens full screen with rotate and stretch', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    await _pumpApp(tester, await _prefs());
    await tester.tap(find.byKey(const ValueKey('fullscreen-button')));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenDisplay), findsOneWidget);
    expect(find.byKey(const ValueKey('fullscreen-stencil')), findsOneWidget);
    expect(
      calls.any(
        (c) =>
            c.method == 'SystemChrome.setPreferredOrientations' &&
            (c.arguments as List).contains('DeviceOrientation.portraitUp'),
      ),
      isTrue,
    );

    // Rotate to landscape and back.
    calls.clear();
    await tester.tap(find.text('Горизонтально'));
    await tester.pump();
    expect(
      calls.any(
        (c) =>
            c.method == 'SystemChrome.setPreferredOrientations' &&
            (c.arguments as List).contains('DeviceOrientation.landscapeLeft'),
      ),
      isTrue,
    );
    expect(find.text('Вертикально'), findsOneWidget);

    // Stretch is on by default; toggle to proportional.
    final settings = Provider.of<SettingsController>(
      tester.element(find.byType(FullscreenDisplay)),
      listen: false,
    );
    expect(settings.fullscreenStretch, isTrue);
    await tester.tap(find.text('Пропорционально'));
    await tester.pump();
    expect(settings.fullscreenStretch, isFalse);
    expect(find.text('Растянуть'), findsOneWidget);

    // Controls auto-hide, tap brings them back, close returns to editor.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.byType(FullscreenDisplay), findsNothing);
    expect(find.byType(EditorScreen), findsOneWidget);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  testWidgets('save adds the design to "My designs" and it can be reopened', (
    tester,
  ) async {
    final prefs = await _prefs();
    await _pumpApp(tester, prefs);
    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Дизайн сохранён'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(DesignRepository(prefs).loadAll(), hasLength(1));

    await tester.tap(find.byTooltip('Мои дизайны'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryScreen), findsOneWidget);
    expect(find.text('8'), findsWidgets);
  });

  testWidgets('gallery duplicate and delete', (tester) async {
    final prefs = await _prefs();
    await _pumpApp(tester, prefs);
    final ctx = tester.element(find.byType(EditorScreen));
    await _editor(tester).save(name: 'A');
    final gallery = Provider.of<GalleryController>(ctx, listen: false);
    gallery.refresh();
    await gallery.duplicate(gallery.designs.first, name: 'B');
    expect(gallery.designs.map((d) => d.name), containsAll(['A', 'B']));
    await gallery.rename(gallery.designs.firstWhere((d) => d.name == 'B'), 'C');
    expect(gallery.designs.map((d) => d.name), containsAll(['A', 'C']));
    await gallery.delete(gallery.designs.firstWhere((d) => d.name == 'C'));
    expect(gallery.designs, hasLength(1));
  });

  testWidgets(
    'every customization tab renders without overflow on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        TrafaretApp(prefs: await _prefs({'locale': 'tg'})),
      );
      await tester.pumpAndSettle();
      for (final tab in ['Ҳуруф', 'Замина', 'Дурахш']) {
        await tester.scrollUntilVisible(
          find.text(tab),
          200,
          scrollable: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        );
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
    },
  );
}
