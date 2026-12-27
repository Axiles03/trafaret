// Regression: bottom sheets must not overflow on small screens or with tall
// (portrait) designs — "A RenderFlex overflowed by 244 pixels on the bottom".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trafaret/app.dart';
import 'package:trafaret/state/editor_controller.dart';
import 'package:trafaret/ui/editor/editor_screen.dart';

import 'test_fonts.dart';

void main() {
  setUpAll(loadStencilFonts);
  for (final sz in [
    const Size(640, 1136),
    const Size(1080, 1920),
    const Size(1170, 2532),
  ]) {
    for (final which in ['actions', 'picker', 'export']) {
      testWidgets('$which $sz', (t) async {
        t.view.physicalSize = sz;
        t.view.devicePixelRatio = sz.width < 700 ? 2 : 3;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({});
        await t.pumpWidget(
          TrafaretApp(prefs: await SharedPreferences.getInstance()),
        );
        await t.pumpAndSettle();
        if (which == 'actions') {
          final ed = Provider.of<EditorController>(
            t.element(find.byType(EditorScreen)),
            listen: false,
          );
          await ed.save(name: 'A');
          await t.tap(find.byTooltip('Мои дизайны'));
          await t.pumpAndSettle();
          await t.tap(find.byTooltip('Действия').first);
          await t.pumpAndSettle();
        } else if (which == 'picker') {
          await t.scrollUntilVisible(
            find.text('Цвет цифр'),
            200,
            scrollable: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          );
          await t.tap(find.text('Цвет цифр'));
          await t.pumpAndSettle();
        } else {
          await t.tap(find.byTooltip('Экспорт'));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
        // Let the editor's debounced draft save finish.
        await t.pump(const Duration(seconds: 3));
        await t.pumpAndSettle();
      });
    }
  }
}
