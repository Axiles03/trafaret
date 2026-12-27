import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/haptics.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stencil_design.dart';
import '../../rendering/stencil_renderer.dart';
import '../../services/export_service.dart';
import '../../state/settings_controller.dart';
import '../common/stencil_view.dart';
import '../common/toast.dart';
import '../common/widgets.dart';

Future<void> showExportSheet(BuildContext context, StencilDesign design) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ExportSheet(design: design),
  );
}

enum _Action { gallery, whatsapp, telegram, share }

class ExportSheet extends StatefulWidget {
  const ExportSheet({super.key, required this.design});
  final StencilDesign design;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  // Mobile browsers have tight canvas memory limits.
  late ExportQuality _quality = kIsWeb
      ? ExportQuality.standard
      : context.read<SettingsController>().exportQuality;
  late bool _transparent = widget.design.isTransparent;
  _Action? _busy;

  StencilDesign get _design => widget.design.copyWith(
    backgroundMode: _transparent
        ? BackgroundMode.transparent
        : BackgroundMode.solid,
  );

  Future<void> _run(_Action action, {Rect? origin}) async {
    if (_busy != null) return;
    final l = context.l10n;
    final service = context.read<ExportService>();
    setState(() => _busy = action);
    try {
      final bytes = await service.renderPng(_design, quality: _quality);
      final name = service.fileNameFor(_design);
      if (!mounted) return;
      if (kIsWeb) {
        await service.shareBytes(bytes, name, origin: origin);
        return;
      }
      switch (action) {
        case _Action.gallery:
          final r = await service.saveToGallery(bytes, name);
          if (!mounted) return;
          switch (r) {
            case GallerySaveResult.success:
              Haptics.success(context);
              AppToast.show(
                context,
                l.t('savedToGallery'),
                subtitle: l.t('savedToGallerySub'),
              );
              Navigator.of(context).pop();
            case GallerySaveResult.permissionDenied:
              _showPermissionDialog();
            case GallerySaveResult.notEnoughSpace:
              AppToast.show(
                context,
                l.t('errorNoSpace'),
                kind: ToastKind.error,
              );
            case GallerySaveResult.failed:
              AppToast.show(context, l.t('errorExport'), kind: ToastKind.error);
          }
        case _Action.whatsapp:
        case _Action.telegram:
        case _Action.share:
          final file = await service.writeTemp(bytes, name);
          await service.share(
            file,
            target: switch (action) {
              _Action.whatsapp => ShareTarget.whatsapp,
              _Action.telegram => ShareTarget.telegram,
              _ => ShareTarget.system,
            },
            origin: origin,
          );
      }
    } catch (e) {
      debugPrint('Export failed: $e');
      if (mounted) {
        AppToast.show(context, l.t('errorExport'), kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _showPermissionDialog() {
    final l = context.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('permissionTitle')),
        content: Text(l.t('permissionBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.t('ok')),
          ),
        ],
      ),
    );
  }

  Rect? _originOf(BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final px = StencilRenderer.exportSize(_design, _quality.width);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.t('export'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320, maxHeight: 190),
              child: StencilView(design: _design, borderRadius: 14),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'PNG · ${px.width.toInt()} × ${px.height.toInt()} px',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),
          SegmentedPills<ExportQuality>(
            values: ExportQuality.values,
            selected: _quality,
            labelOf: (q) => l.t('quality_${q.name}'),
            onChanged: (q) => setState(() => _quality = q),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(
              l.t('transparentPng'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              l.t('transparentPngSub'),
              style: const TextStyle(fontSize: 12.5),
            ),
            value: _transparent,
            onChanged: (v) => setState(() => _transparent = v),
          ),
          const SizedBox(height: 8),
          _ActionTile(
            icon: Icons.download_rounded,
            label: l.t('saveToGallery'),
            primary: true,
            busy: _busy == _Action.gallery,
            onTap: () => _run(_Action.gallery),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  tint: const Color(0xFF25D366),
                  busy: _busy == _Action.whatsapp,
                  onTap: () => _run(_Action.whatsapp),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionTile(
                  icon: Icons.send_rounded,
                  label: 'Telegram',
                  tint: const Color(0xFF2AABEE),
                  busy: _busy == _Action.telegram,
                  onTap: () => _run(_Action.telegram),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (ctx) => _ActionTile(
              icon: Icons.ios_share_rounded,
              label: l.t('shareOther'),
              busy: _busy == _Action.share,
              onTap: () => _run(_Action.share, origin: _originOf(ctx)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.busy = false,
    this.primary = false,
    this.tint,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool busy;
  final bool primary;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : AppColors.ink;
    return PressableScale(
      onTap: busy ? null : onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: primary ? AppColors.ink : const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: busy
                  ? CircularProgressIndicator(strokeWidth: 2.2, color: fg)
                  : Icon(icon, size: 22, color: tint ?? fg),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
