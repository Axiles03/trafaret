import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/haptics.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stencil_design.dart';
import '../../state/editor_controller.dart';
import '../../state/gallery_controller.dart';
import '../common/app_logo.dart';
import '../common/stencil_view.dart';
import '../common/toast.dart';
import '../common/widgets.dart';
import '../display/fullscreen_display.dart';
import '../export/export_sheet.dart';
import '../gallery/gallery_screen.dart';
import '../settings/settings_screen.dart';
import 'widgets/color_controls.dart';
import 'widgets/customize_panel.dart';
import 'widgets/preset_strip.dart';
import 'widgets/number_editor.dart';

class EditorScreen extends StatelessWidget {
  const EditorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Tap outside a text field to dismiss the keyboard.
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        appBar: const _EditorAppBar(),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 760;
            if (wide) {
              // Tablets / landscape: preview left, controls right.
              return Row(
                children: [
                  const Expanded(
                    flex: 5,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: _PreviewArea(),
                      ),
                    ),
                  ),
                  Expanded(flex: 4, child: _Controls()),
                ],
              );
            }
            return Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.42,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: _PreviewArea(),
                  ),
                ),
                Expanded(child: _Controls()),
              ],
            );
          },
        ),
        bottomNavigationBar: const _BottomBar(),
      ),
    );
  }
}

class _EditorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _EditorAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          const AppLogo(size: 34),
          const SizedBox(width: 10),
          Flexible(
            child: Text(l.t('appName'), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: l.t('myDesigns'),
          icon: const Icon(Icons.grid_view_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const GalleryScreen()),
          ),
        ),
        IconButton(
          tooltip: l.t('settings'),
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _PreviewArea extends StatelessWidget {
  const _PreviewArea();

  @override
  Widget build(BuildContext context) {
    final design = context.select<EditorController, StencilDesign>(
      (c) => c.design,
    );
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: GestureDetector(
            onTap: () {
              Haptics.light(context);
              FocusManager.instance.primaryFocus?.unfocus();
              openFullscreenDisplay(context, design);
            },
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.preview + 4),
                    color: AppColors.surface,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(6),
                  child: StencilView(
                    design: design,
                    borderRadius: AppRadii.preview,
                  ),
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Container(
                    key: const ValueKey('fullscreen-button'),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (design.id != null) ...[
                const Icon(
                  Icons.bookmark_rounded,
                  size: 14,
                  color: AppColors.inkSoft,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    design.name ?? l.t('untitled'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () {
                    context.read<EditorController>().detach();
                    AppToast.show(
                      context,
                      l.t('newDesignStarted'),
                      kind: ToastKind.info,
                    );
                  },
                  child: Text(
                    l.t('saveAsNew'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ] else
                Flexible(
                  child: Text(
                    l.t('tapToFullscreen'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: const [
        NumberEditor(),
        SizedBox(height: 12),
        PresetSection(),
        SizedBox(height: 12),
        ColorControls(),
        SizedBox(height: 12),
        CustomizePanel(),
        SizedBox(height: 28),
        _MadeWithFooter(),
        SizedBox(height: 8),
      ],
    );
  }
}

class _MadeWithFooter extends StatelessWidget {
  const _MadeWithFooter();

  @override
  Widget build(BuildContext context) {
    return Center(child: TojikSoftCredit(label: context.tr('madeWith')));
  }
}

class _BottomBar extends StatefulWidget {
  const _BottomBar();

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar> {
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    final l = context.l10n;
    final ctrl = context.read<EditorController>();
    final gallery = context.read<GalleryController>();
    final wasSaved = ctrl.isSavedDesign;
    setState(() => _saving = true);
    try {
      final d = ctrl.design;
      await ctrl.save(name: d.name ?? d.number);
      gallery.refresh();
      if (!mounted) return;
      Haptics.success(context);
      AppToast.show(
        context,
        l.t(wasSaved ? 'designUpdated' : 'designSaved'),
        subtitle: l.t('designSavedSub'),
      );
    } catch (e) {
      if (mounted) {
        AppToast.show(context, l.t('errorSave'), kind: ToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              SizedBox(
                height: 56,
                width: 56,
                child: Tooltip(
                  message: l.t('export'),
                  child: PressableScale(
                    onTap: () {
                      Haptics.light(context);
                      showExportSheet(
                        context,
                        context.read<EditorController>().design,
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F2F5),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.ios_share_rounded),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PressableScale(
                  onTap: _save,
                  scale: 0.97,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: _saving
                          ? const SizedBox(
                              key: ValueKey('busy'),
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              key: const ValueKey('idle'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.bookmark_add_rounded,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    l.t('save'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
