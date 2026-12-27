import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trafaret/models/stencil_design.dart';
import 'package:trafaret/models/stencil_font.dart';
import 'package:trafaret/models/stencil_number.dart';

void main() {
  test('defaults: number 8, neon green, bold classic font', () {
    const d = StencilDesign();
    expect(d.text, '8');
    expect(d.font, StencilFont.classic);
    expect(d.presetId, 'neon_green');
    expect(d.isTransparent, isFalse);
  });

  test('copyWith clamps out-of-range values', () {
    final d = const StencilDesign().copyWith(
      size: 5,
      letterSpacing: -3,
      thickness: 1,
      offsetX: 2,
      offsetY: -2,
      glowIntensity: 7,
      glowRadius: double.nan,
    );
    expect(d.size, StencilDesign.maxSize);
    expect(d.letterSpacing, StencilDesign.minLetterSpacing);
    expect(d.thickness, StencilDesign.maxThickness);
    expect(d.offsetX, StencilDesign.maxOffset);
    expect(d.offsetY, -StencilDesign.maxOffset);
    expect(d.glowIntensity, 1);
    expect(d.glowRadius, 0);
  });

  test('copyWith sanitizes the number', () {
    expect(const StencilDesign().copyWith(number: '4x2').number, '42');
    expect(const StencilDesign().copyWith(number: '').number, '8');
  });

  test('copyWith can clear nullable fields', () {
    final d = const StencilDesign(
      id: 'x',
      name: 'n',
    ).copyWith(id: null, name: null);
    expect(d.id, isNull);
    expect(d.name, isNull);
  });

  test('JSON round trip preserves the look', () {
    final d = const StencilDesign().copyWith(
      id: 'abc',
      name: 'Моя',
      number: '105',
      digitColor: const Color(0xFFFFD700),
      backgroundColor: const Color(0xFF071426),
      backgroundMode: BackgroundMode.transparent,
      aspect: StencilAspect.r9x16,
      font: StencilFont.futuristic,
      size: 0.5,
      letterSpacing: 0.1,
      thickness: 0.02,
      offsetX: 0.1,
      offsetY: -0.05,
      glowEnabled: true,
      glowIntensity: 0.8,
      glowRadius: 0.4,
      createdAt: DateTime(2026, 1, 2),
    );
    final back = StencilDesign.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>,
    );
    expect(back.sameLook(d), isTrue);
    expect(back.id, 'abc');
    expect(back.name, 'Моя');
    expect(back.text, '105');
    expect(back.createdAt, DateTime(2026, 1, 2));
  });

  test('fromJson tolerates corrupt data', () {
    final d = StencilDesign.fromJson({
      'number': '12a',
      'font': 'nope',
      'size': 'big',
      'aspect': 42,
    });
    expect(d.number, StencilNumber.defaultValue);
    expect(d.font, StencilFont.classic);
    expect(d.size, StencilDesign.defaultSize);
    expect(d.aspect, StencilAspect.r3x4);
  });
}
