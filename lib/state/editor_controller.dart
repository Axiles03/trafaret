import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/color_preset.dart';
import '../models/stencil_design.dart';
import '../models/stencil_font.dart';
import '../models/stencil_number.dart';
import '../services/design_repository.dart';

/// Holds the design being edited. All mutations go through here so the UI
/// stays free of business logic.
class EditorController extends ChangeNotifier {
  EditorController(this._repo, {StencilDesign? initial})
    : _design = initial ?? _repo.loadDraft() ?? const StencilDesign();

  final DesignRepository _repo;
  StencilDesign _design;
  Timer? _draftTimer;

  StencilDesign get design => _design;

  /// Whether the current design is linked to an entry in "My designs".
  bool get isSavedDesign => _design.id != null;

  ColorPreset? get activePreset =>
      ColorPresets.match(_design.digitColor, _design.backgroundColor);

  /// True when colors differ from the preset they originated from.
  bool get colorsModified {
    final p = _design.preset;
    if (p == null) return false;
    return !p.matches(_design.digitColor, _design.backgroundColor);
  }

  void _update(StencilDesign next) {
    if (identical(next, _design)) return;
    _design = next;
    notifyListeners();
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 400), () {
      _repo.saveDraft(_design);
    });
  }

  // ---- Number -------------------------------------------------------------
  /// Sets the stencil number; invalid input (empty, non-digits, too long)
  /// is ignored so the design always stays valid.
  void setNumber(String n) {
    if (StencilNumber.isValid(n)) _update(_design.copyWith(number: n));
  }

  void stepNumber(int delta) => _update(
    _design.copyWith(number: StencilNumber.step(_design.number, delta)),
  );

  // ---- Colors -------------------------------------------------------------
  void applyPreset(ColorPreset p) => _update(
    _design.copyWith(
      digitColor: p.digit,
      backgroundColor: p.background,
      presetId: p.id,
      backgroundMode: BackgroundMode.solid,
    ),
  );

  void setDigitColor(Color c) => _update(_design.copyWith(digitColor: c));

  void setBackgroundColor(Color c) => _update(
    _design.copyWith(backgroundColor: c, backgroundMode: BackgroundMode.solid),
  );

  /// Restores both colors of the preset the design is based on.
  void resetToPreset() {
    final p = _design.preset ?? ColorPresets.defaultPreset;
    applyPreset(p);
  }

  void setBackgroundMode(BackgroundMode m) =>
      _update(_design.copyWith(backgroundMode: m));

  void setAspect(StencilAspect a) => _update(_design.copyWith(aspect: a));

  // ---- Typography ---------------------------------------------------------
  void setFont(StencilFont f) => _update(_design.copyWith(font: f));
  void setSize(double v) => _update(_design.copyWith(size: v));
  void setLetterSpacing(double v) =>
      _update(_design.copyWith(letterSpacing: v));
  void setThickness(double v) => _update(_design.copyWith(thickness: v));
  void setOffsetX(double v) => _update(_design.copyWith(offsetX: v));
  void setOffsetY(double v) => _update(_design.copyWith(offsetY: v));

  void resetTypography() => _update(
    _design.copyWith(
      size: StencilDesign.defaultSize,
      letterSpacing: 0,
      thickness: 0,
      offsetX: 0,
      offsetY: 0,
    ),
  );

  void resetPosition() => _update(_design.copyWith(offsetX: 0, offsetY: 0));

  // ---- Glow ---------------------------------------------------------------
  void setGlowEnabled(bool v) => _update(_design.copyWith(glowEnabled: v));
  void setGlowIntensity(double v) =>
      _update(_design.copyWith(glowIntensity: v));
  void setGlowRadius(double v) => _update(_design.copyWith(glowRadius: v));

  void applyGlowPreset({required bool neon}) => _update(
    _design.copyWith(
      glowEnabled: true,
      glowIntensity: neon ? 0.95 : StencilDesign.defaultGlowIntensity,
      glowRadius: neon ? 0.6 : StencilDesign.defaultGlowRadius,
    ),
  );

  // ---- Lifecycle ----------------------------------------------------------
  /// Loads a design (e.g. from "My designs") into the editor.
  void load(StencilDesign d) => _update(d);

  /// Starts a fresh, unsaved design keeping the current look.
  void detach() =>
      _update(_design.copyWith(id: null, name: null, createdAt: null));

  void newDesign() => _update(const StencilDesign());

  /// Saves into "My designs" (updates when already saved) and returns it.
  Future<StencilDesign> save({String? name}) async {
    final stored = await _repo.save(
      name == null ? _design : _design.copyWith(name: name),
    );
    _design = stored;
    notifyListeners();
    await _repo.saveDraft(_design);
    return stored;
  }

  /// Called when a design is removed from the gallery.
  void onDesignDeleted(String id) {
    if (_design.id == id) detach();
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _repo.saveDraft(_design);
    super.dispose();
  }
}
