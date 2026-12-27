import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/stencil_design.dart';

/// Local persistence of saved designs ("My designs") and the editor draft.
///
/// Designs are small JSON documents; previews are re-rendered on the fly by
/// the stencil engine, so no image files need to be stored or kept in sync.
class DesignRepository {
  DesignRepository(this._prefs);

  static const _designsKey = 'designs_v1';
  static const _draftKey = 'editor_draft_v1';
  static const _uuid = Uuid();

  final SharedPreferences _prefs;

  List<StencilDesign> loadAll() {
    final raw = _prefs.getString(_designsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final out = <StencilDesign>[];
      for (final e in list) {
        if (e is Map<String, dynamic>) {
          final d = StencilDesign.fromJson(e);
          if (d.id != null) out.add(d);
        }
      }
      out.sort(
        (a, b) =>
            (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      );
      return out;
    } catch (e) {
      debugPrint('DesignRepository: corrupt data ignored: $e');
      return [];
    }
  }

  Future<void> _write(List<StencilDesign> designs) async {
    await _prefs.setString(
      _designsKey,
      jsonEncode(designs.map((d) => d.toJson()).toList()),
    );
  }

  /// Inserts or updates [design] and returns the stored version.
  Future<StencilDesign> save(StencilDesign design) async {
    final now = DateTime.now();
    final all = loadAll();
    final stored = design.copyWith(
      id: design.id ?? _uuid.v4(),
      createdAt: design.createdAt ?? now,
      updatedAt: now,
    );
    final i = all.indexWhere((d) => d.id == stored.id);
    if (i >= 0) {
      all[i] = stored;
    } else {
      all.insert(0, stored);
    }
    await _write(all);
    return stored;
  }

  Future<StencilDesign> duplicate(StencilDesign design, {String? name}) {
    return save(
      design.copyWith(id: null, createdAt: null, name: name ?? design.name),
    );
  }

  Future<void> delete(String id) async {
    final all = loadAll()..removeWhere((d) => d.id == id);
    await _write(all);
  }

  StencilDesign? loadDraft() {
    final raw = _prefs.getString(_draftKey);
    if (raw == null) return null;
    try {
      return StencilDesign.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDraft(StencilDesign design) =>
      _prefs.setString(_draftKey, jsonEncode(design.toJson()));
}
