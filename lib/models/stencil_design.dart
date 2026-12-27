import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'color_preset.dart';
import 'stencil_font.dart';
import 'stencil_number.dart';

enum BackgroundMode { solid, transparent }

/// Supported stencil proportions (width : height).
enum StencilAspect {
  r9x16(9 / 16, '9:16'),
  r3x4(3 / 4, '3:4'),
  r1x1(1.0, '1:1'),
  r4x3(4 / 3, '4:3'),
  r2x1(2.0, '2:1');

  const StencilAspect(this.ratio, this.label);
  final double ratio;
  final String label;

  static StencilAspect fromName(String? n) =>
      values.firstWhere((a) => a.name == n, orElse: () => StencilAspect.r3x4);
}

/// Complete, serializable description of one stencil design.
///
/// All geometry is stored relative to the canvas so the same design renders
/// identically at preview size and at any export resolution.
@immutable
class StencilDesign {
  const StencilDesign({
    this.id,
    this.name,
    this.number = StencilNumber.defaultValue,
    this.digitColor = const Color(0xFF39FF14),
    this.backgroundColor = const Color(0xFF000000),
    this.presetId = 'neon_green',
    this.backgroundMode = BackgroundMode.solid,
    this.aspect = StencilAspect.r3x4,
    this.font = StencilFont.classic,
    this.size = defaultSize,
    this.letterSpacing = 0.0,
    this.thickness = 0.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.glowEnabled = false,
    this.glowIntensity = defaultGlowIntensity,
    this.glowRadius = defaultGlowRadius,
    this.createdAt,
    this.updatedAt,
  });

  // Ranges for the editor controls (shared with tests and the renderer).
  static const double defaultSize = 0.72;
  static const double minSize = 0.30;
  static const double maxSize = 0.90;
  static const double minLetterSpacing = -0.10;
  static const double maxLetterSpacing = 0.40;
  static const double maxThickness = 0.06;
  static const double maxOffset = 0.30;
  static const double defaultGlowIntensity = 0.45;
  static const double defaultGlowRadius = 0.25;

  /// Identifier inside "My designs"; null for an unsaved draft.
  final String? id;
  final String? name;

  /// The digits shown on the stencil, e.g. "8" (always valid, see
  /// [StencilNumber]).
  final String number;
  final Color digitColor;
  final Color backgroundColor;

  /// Preset the colors originated from (used by "reset to preset").
  final String? presetId;
  final BackgroundMode backgroundMode;
  final StencilAspect aspect;
  final StencilFont font;

  /// Digit height as a fraction of the canvas height.
  final double size;

  /// Extra spacing between characters, in em.
  final double letterSpacing;

  /// Extra outline thickness, in em (0 = font's native weight).
  final double thickness;

  /// Position offsets as fractions of canvas width / height.
  final double offsetX;
  final double offsetY;

  final bool glowEnabled;

  /// 0..1
  final double glowIntensity;

  /// 0..1 (mapped to a blur radius relative to the canvas height)
  final double glowRadius;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isTransparent => backgroundMode == BackgroundMode.transparent;

  String get text => number;

  ColorPreset? get preset => ColorPresets.byId(presetId);

  static StencilDesign fromPreset(ColorPreset p) => StencilDesign(
    digitColor: p.digit,
    backgroundColor: p.background,
    presetId: p.id,
  );

  static double _clamp(double v, double lo, double hi) =>
      v.isNaN ? lo : v.clamp(lo, hi).toDouble();

  StencilDesign copyWith({
    Object? id = _sentinel,
    Object? name = _sentinel,
    String? number,
    Color? digitColor,
    Color? backgroundColor,
    Object? presetId = _sentinel,
    BackgroundMode? backgroundMode,
    StencilAspect? aspect,
    StencilFont? font,
    double? size,
    double? letterSpacing,
    double? thickness,
    double? offsetX,
    double? offsetY,
    bool? glowEnabled,
    double? glowIntensity,
    double? glowRadius,
    Object? createdAt = _sentinel,
    Object? updatedAt = _sentinel,
  }) {
    return StencilDesign(
      id: identical(id, _sentinel) ? this.id : id as String?,
      name: identical(name, _sentinel) ? this.name : name as String?,
      number: number == null ? this.number : StencilNumber.sanitize(number),
      digitColor: digitColor ?? this.digitColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      presetId: identical(presetId, _sentinel)
          ? this.presetId
          : presetId as String?,
      backgroundMode: backgroundMode ?? this.backgroundMode,
      aspect: aspect ?? this.aspect,
      font: font ?? this.font,
      size: _clamp(size ?? this.size, minSize, maxSize),
      letterSpacing: _clamp(
        letterSpacing ?? this.letterSpacing,
        minLetterSpacing,
        maxLetterSpacing,
      ),
      thickness: _clamp(thickness ?? this.thickness, 0, maxThickness),
      offsetX: _clamp(offsetX ?? this.offsetX, -maxOffset, maxOffset),
      offsetY: _clamp(offsetY ?? this.offsetY, -maxOffset, maxOffset),
      glowEnabled: glowEnabled ?? this.glowEnabled,
      glowIntensity: _clamp(glowIntensity ?? this.glowIntensity, 0, 1),
      glowRadius: _clamp(glowRadius ?? this.glowRadius, 0, 1),
      createdAt: identical(createdAt, _sentinel)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _sentinel)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  /// Whether two designs look the same (ignores id, name and timestamps).
  bool sameLook(StencilDesign o) =>
      o.number == number &&
      o.digitColor == digitColor &&
      o.backgroundColor == backgroundColor &&
      o.backgroundMode == backgroundMode &&
      o.aspect == aspect &&
      o.font == font &&
      o.size == size &&
      o.letterSpacing == letterSpacing &&
      o.thickness == thickness &&
      o.offsetX == offsetX &&
      o.offsetY == offsetY &&
      o.glowEnabled == glowEnabled &&
      o.glowIntensity == glowIntensity &&
      o.glowRadius == glowRadius;

  Map<String, dynamic> toJson() => {
    'v': 1,
    'id': id,
    'name': name,
    'number': number,
    'digitColor': digitColor.toARGB32(),
    'backgroundColor': backgroundColor.toARGB32(),
    'presetId': presetId,
    'backgroundMode': backgroundMode.name,
    'aspect': aspect.name,
    'font': font.name,
    'size': size,
    'letterSpacing': letterSpacing,
    'thickness': thickness,
    'offsetX': offsetX,
    'offsetY': offsetY,
    'glowEnabled': glowEnabled,
    'glowIntensity': glowIntensity,
    'glowRadius': glowRadius,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  /// Tolerant parser: missing or corrupt fields fall back to defaults.
  factory StencilDesign.fromJson(Map<String, dynamic> j) {
    const d = StencilDesign();
    double dbl(String k, double def) {
      final v = j[k];
      return v is num ? v.toDouble() : def;
    }

    String? str(String k) {
      final v = j[k];
      return v is String ? v : null;
    }

    int? integer(String k) {
      final v = j[k];
      return v is num ? v.toInt() : null;
    }

    return d.copyWith(
      id: str('id'),
      name: str('name'),
      number: StencilNumber.isValid(str('number'))
          ? str('number')
          : StencilNumber.defaultValue,
      digitColor: integer('digitColor') != null
          ? Color(integer('digitColor')!)
          : d.digitColor,
      backgroundColor: integer('backgroundColor') != null
          ? Color(integer('backgroundColor')!)
          : d.backgroundColor,
      presetId: str('presetId'),
      backgroundMode: j['backgroundMode'] == 'transparent'
          ? BackgroundMode.transparent
          : BackgroundMode.solid,
      aspect: StencilAspect.fromName(str('aspect')),
      font: StencilFont.fromName(str('font')),
      size: dbl('size', d.size),
      letterSpacing: dbl('letterSpacing', d.letterSpacing),
      thickness: dbl('thickness', d.thickness),
      offsetX: dbl('offsetX', 0),
      offsetY: dbl('offsetY', 0),
      glowEnabled: j['glowEnabled'] == true,
      glowIntensity: dbl('glowIntensity', d.glowIntensity),
      glowRadius: dbl('glowRadius', d.glowRadius),
      createdAt: DateTime.tryParse(str('createdAt') ?? ''),
      updatedAt: DateTime.tryParse(str('updatedAt') ?? ''),
    );
  }
}

const Object _sentinel = Object();
