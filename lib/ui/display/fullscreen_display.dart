import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/haptics.dart';
import '../../l10n/app_localizations.dart';
import '../../models/stencil_design.dart';
import '../../rendering/stencil_renderer.dart';
import '../../services/display_service.dart';
import '../../state/settings_controller.dart';

/// Opens the number full screen, e.g. to show it to passengers.
Future<void> openFullscreenDisplay(BuildContext context, StencilDesign design) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, _, _) => FullscreenDisplay(design: design),
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(
            begin: 0.94,
            end: 1.0,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ),
  );
}

/// Full-screen number display. The digits fill the whole screen (stretched
/// to fit by default) in portrait or landscape; tap to show the controls.
class FullscreenDisplay extends StatefulWidget {
  const FullscreenDisplay({super.key, required this.design});

  final StencilDesign design;

  @override
  State<FullscreenDisplay> createState() => _FullscreenDisplayState();
}

class _FullscreenDisplayState extends State<FullscreenDisplay> {
  late final DisplayService _display = context.read<DisplayService>();
  bool _landscape = false;
  bool _controlsVisible = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _display.enterFullscreen(landscape: _landscape);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _display.exitFullscreen();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  void _rotate() {
    Haptics.light(context);
    setState(() => _landscape = !_landscape);
    _display.setOrientation(landscape: _landscape);
    _scheduleHide();
  }

  void _toggleStretch() {
    Haptics.selection(context);
    final s = context.read<SettingsController>();
    s.setFullscreenStretch(!s.fullscreenStretch);
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.design;
    final stretch = context.select<SettingsController, bool>(
      (s) => s.fullscreenStretch,
    );
    // Transparent designs are shown on black so the digits stay visible.
    final shown = d.isTransparent
        ? d.copyWith(
            backgroundMode: BackgroundMode.solid,
            backgroundColor: Colors.black,
          )
        : d;

    return Scaffold(
      backgroundColor: shown.backgroundColor,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              // Browsers cannot lock orientation, so turn the digits instead.
              child: RotatedBox(
                quarterTurns:
                    kIsWeb &&
                        _landscape &&
                        MediaQuery.orientationOf(context) ==
                            Orientation.portrait
                    ? 1
                    : 0,
                child: CustomPaint(
                  key: const ValueKey('fullscreen-stencil'),
                  painter: StencilPainter(shown, fill: true, stretch: stretch),
                  size: Size.infinite,
                ),
              ),
            ),
            SafeArea(
              child: IgnorePointer(
                ignoring: !_controlsVisible,
                child: AnimatedOpacity(
                  opacity: _controlsVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _RoundButton(
                          icon: Icons.close_rounded,
                          tooltip: l.t('close'),
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        left: 12,
                        right: 12,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _PillButton(
                                    icon: _landscape
                                        ? Icons.stay_current_portrait_rounded
                                        : Icons.stay_current_landscape_rounded,
                                    label: l.t(
                                      _landscape
                                          ? 'rotatePortrait'
                                          : 'rotateLandscape',
                                    ),
                                    onTap: _rotate,
                                  ),
                                  const SizedBox(width: 6),
                                  _PillButton(
                                    icon: stretch
                                        ? Icons.fit_screen_rounded
                                        : Icons.open_in_full_rounded,
                                    label: l.t(
                                      stretch ? 'proportional' : 'stretch',
                                    ),
                                    onTap: _toggleStretch,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        iconSize: 26,
        color: Colors.white,
        icon: Icon(icon),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
