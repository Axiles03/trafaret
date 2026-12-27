import 'dart:io';

import 'package:flutter/services.dart';
import 'package:trafaret/models/stencil_font.dart';

const _files = {
  'ArchivoBlack': 'ArchivoBlack-Regular.ttf',
  'DSEG7': 'DSEG7Classic-Bold.ttf',
  'RussoOne': 'RussoOne-Regular.ttf',
  'Bungee': 'Bungee-Regular.ttf',
  'Oswald': 'Oswald-VF.ttf',
  'Outfit': 'Outfit-VF.ttf',
  'Orbitron': 'Orbitron-VF.ttf',
};

bool _loaded = false;

/// Loads the bundled stencil fonts so tests render real glyphs.
Future<void> loadStencilFonts() async {
  if (_loaded) return;
  for (final f in StencilFont.values) {
    final bytes = File('assets/fonts/${_files[f.family]}').readAsBytesSync();
    final loader = FontLoader(f.family)
      ..addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    await loader.load();
  }
  _loaded = true;
}
