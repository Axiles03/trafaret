import 'package:flutter/foundation.dart';

import '../models/stencil_design.dart';
import '../services/design_repository.dart';

/// "My designs" list state.
class GalleryController extends ChangeNotifier {
  GalleryController(this._repo) {
    _designs = _repo.loadAll();
  }

  final DesignRepository _repo;
  late List<StencilDesign> _designs;

  List<StencilDesign> get designs => List.unmodifiable(_designs);
  bool get isEmpty => _designs.isEmpty;

  void refresh() {
    _designs = _repo.loadAll();
    notifyListeners();
  }

  Future<StencilDesign> duplicate(StencilDesign d, {String? name}) async {
    final copy = await _repo.duplicate(d, name: name);
    refresh();
    return copy;
  }

  Future<void> rename(StencilDesign d, String name) async {
    final trimmed = name.trim();
    await _repo.save(d.copyWith(name: trimmed.isEmpty ? null : trimmed));
    refresh();
  }

  Future<void> delete(StencilDesign d) async {
    if (d.id == null) return;
    await _repo.delete(d.id!);
    refresh();
  }

  /// Re-inserts a design after an undo.
  Future<void> restore(StencilDesign d) async {
    await _repo.save(d);
    refresh();
  }
}
