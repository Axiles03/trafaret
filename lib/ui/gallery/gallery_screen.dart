import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/haptics.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stencil_design.dart';
import '../../state/editor_controller.dart';
import '../../state/gallery_controller.dart';
import '../common/stencil_view.dart';
import '../common/toast.dart';
import '../common/widgets.dart';
import '../export/export_sheet.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final designs = context.select<GalleryController, List<StencilDesign>>(
      (g) => g.designs,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('myDesigns')),
        actions: [
          if (designs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${designs.length}',
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: designs.isEmpty
            ? const _EmptyState(key: ValueKey('empty'))
            : LayoutBuilder(
                key: const ValueKey('grid'),
                builder: (context, c) {
                  final columns = (c.maxWidth / 220).floor().clamp(2, 5);
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.92,
                    ),
                    itemCount: designs.length,
                    itemBuilder: (context, i) => _Staggered(
                      index: i,
                      child: _DesignCard(
                        key: ValueKey(designs[i].id),
                        design: designs[i],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Fade + slide-in for grid items, staggered by index.
class _Staggered extends StatelessWidget {
  const _Staggered({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + (index.clamp(0, 10) * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 18),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.collections_bookmark_outlined,
                size: 38,
                color: AppColors.inkFaint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l.t('emptyTitle'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l.t('emptyBody'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.inkSoft, height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.edit_rounded),
              label: Text(l.t('createDesign')),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({super.key, required this.design});
  final StencilDesign design;

  void _open(BuildContext context) {
    Haptics.selection(context);
    context.read<EditorController>().load(design);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final presetName =
        design.preset != null &&
            design.preset!.matches(design.digitColor, design.backgroundColor)
        ? l.t('preset_${design.presetId}')
        : l.t('customColors');

    return PressableScale(
      onTap: () => _open(context),
      onLongPress: () => _showActions(context),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Center(
                child: StencilView(
                  design: design,
                  borderRadius: 12,
                  animate: false,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        design.name ?? design.number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          ColorDot(
                            color: design.digitColor,
                            second: design.isTransparent
                                ? Colors.white
                                : design.backgroundColor,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${design.number} · $presetName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: l.t('actions'),
                    icon: const Icon(Icons.more_horiz_rounded, size: 20),
                    onPressed: () => _showActions(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
    final l = context.l10n;
    Haptics.light(context);
    final gallery = context.read<GalleryController>();
    final editor = context.read<EditorController>();
    final action = await showModalBottomSheet<String>(
      context: context,
      // Scrollable so the sheet never overflows on small screens or with
      // tall (portrait) designs.
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 0, 40, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 140),
                  child: StencilView(design: design, animate: false),
                ),
              ),
              _tile(ctx, 'open', Icons.edit_rounded, l.t('openEdit')),
              _tile(ctx, 'duplicate', Icons.copy_rounded, l.t('duplicate')),
              _tile(
                ctx,
                'rename',
                Icons.drive_file_rename_outline_rounded,
                l.t('rename'),
              ),
              _tile(ctx, 'export', Icons.ios_share_rounded, l.t('shareExport')),
              _tile(
                ctx,
                'delete',
                Icons.delete_outline_rounded,
                l.t('delete'),
                danger: true,
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;

    switch (action) {
      case 'open':
        _open(context);
      case 'duplicate':
        await gallery.duplicate(
          design,
          name: '${design.name ?? design.number} ${l.t('copySuffix')}',
        );
        if (context.mounted) AppToast.show(context, l.t('duplicated'));
      case 'rename':
        final name = await _promptRename(context, design.name ?? design.number);
        if (name != null) {
          await gallery.rename(design, name);
          if (editor.design.id == design.id) {
            editor.load(editor.design.copyWith(name: name.trim()));
          }
        }
      case 'export':
        await showExportSheet(context, design);
      case 'delete':
        final ok = await _confirmDelete(context);
        if (ok != true) return;
        await gallery.delete(design);
        editor.onDesignDeleted(design.id!);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l.t('deleted')),
              action: SnackBarAction(
                label: l.t('undo'),
                textColor: Colors.white,
                onPressed: () => gallery.restore(design),
              ),
            ),
          );
    }
  }

  Widget _tile(
    BuildContext ctx,
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger ? AppColors.danger : AppColors.ink;
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      onTap: () => Navigator.pop(ctx, value),
    );
  }

  Future<String?> _promptRename(BuildContext context, String current) {
    final l = context.l10n;
    final c = TextEditingController(text: current);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('rename')),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: l.t('designName')),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
            child: Text(l.t('save')),
          ),
        ],
      ),
    ).whenComplete(() {
      // Dispose after the dialog's exit animation has finished.
      Future<void>.delayed(const Duration(milliseconds: 400), c.dispose);
    });
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    final l = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('deleteConfirmTitle')),
        content: Text(l.t('deleteConfirmBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: Text(l.t('delete')),
          ),
        ],
      ),
    );
  }
}
