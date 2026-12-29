import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _accent = Color(0xFFFF5A1F);

/// Keeps the existing font families and theme while refining shared surfaces.
ThemeData polishKhulasaTheme(ThemeData base) {
  final dark = base.brightness == Brightness.dark;
  final background = dark ? const Color(0xFF121212) : const Color(0xFFE9EAE6);
  final surface = dark ? const Color(0xFF1E1E1D) : const Color(0xFFF7F7F5);
  final field = dark ? const Color(0xFF1A1A19) : Colors.white;
  final line = dark ? const Color(0xFF30302D) : const Color(0xFFD3D4CF);
  final ink = dark ? const Color(0xFFF2F2EF) : const Color(0xFF141414);
  final secondary = dark ? const Color(0xFFA9AAA5) : const Color(0xFF5C5D59);
  final soft = dark ? const Color(0xFF262624) : const Color(0xFFE1E2DD);
  final error = dark ? const Color(0xFFFF6B7A) : const Color(0xFFC4122F);
  final scheme = base.colorScheme.copyWith(
    primary: ink, onPrimary: background,
    secondary: _accent, onSecondary: const Color(0xFF141414),
    surface: surface, onSurface: ink, onSurfaceVariant: secondary,
    surfaceContainerLow: surface, surfaceContainer: soft,
    outline: line, outlineVariant: line,
    error: error, onError: dark ? const Color(0xFF141414) : Colors.white,
    surfaceTint: Colors.transparent,
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width));
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    dividerColor: line,
    cardTheme: base.cardTheme.copyWith(
      color: surface, surfaceTintColor: Colors.transparent, elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: line)),
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: background, foregroundColor: ink,
      surfaceTintColor: Colors.transparent, elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: surface, surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true, fillColor: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(line), enabledBorder: border(line),
      focusedBorder: border(ink, 1.5), errorBorder: border(error),
      focusedErrorBorder: border(error, 1.5),
      hintStyle: base.textTheme.bodyMedium?.copyWith(color: secondary),
    ),
    filledButtonTheme: FilledButtonThemeData(style:
      (base.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled) ? soft : ink),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled) ? secondary : background),
        shape: WidgetStatePropertyAll(shape),
        minimumSize: const WidgetStatePropertyAll(Size(48, 46)),
        elevation: const WidgetStatePropertyAll(0),
      )),
    outlinedButtonTheme: OutlinedButtonThemeData(style:
      (base.outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
        shape: WidgetStatePropertyAll(shape),
        side: WidgetStatePropertyAll(BorderSide(color: line)),
        minimumSize: const WidgetStatePropertyAll(Size(48, 46)),
      )),
    snackBarTheme: base.snackBarTheme.copyWith(
      backgroundColor: ink, contentTextStyle: base.textTheme.bodyMedium?.copyWith(color: background),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Preference belongs to the device, never to the authentication session.
class KhulasaAppearance extends InheritedWidget {
  final ThemeMode mode;
  final bool busy;
  final Future<void> Function(ThemeMode, Offset, bool) change;

  const KhulasaAppearance({super.key, required this.mode, required this.busy,
    required this.change, required super.child});

  static KhulasaAppearance? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KhulasaAppearance>();

  @override
  bool updateShouldNotify(KhulasaAppearance oldWidget) =>
      mode != oldWidget.mode || busy != oldWidget.busy;
}

/// A single live app tree. The old frame is revealed away, not a second Navigator.
class KhulasaThemeHost extends StatefulWidget {
  final Widget Function(BuildContext, ThemeMode) builder;
  const KhulasaThemeHost({super.key, required this.builder});

  @override
  State<KhulasaThemeHost> createState() => _KhulasaThemeHostState();
}

class _KhulasaThemeHostState extends State<KhulasaThemeHost>
    with SingleTickerProviderStateMixin {
  static const _preference = 'khulasa.theme.mode';
  final _boundaryKey = GlobalKey();
  late final AnimationController _wipe;
  ThemeMode _mode = ThemeMode.system;
  SharedPreferences? _preferences;
  bool _busy = false;
  bool _explicitChoice = false;
  ui.Image? _previousFrame;
  Offset _origin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _wipe = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
    _restore();
  }

  Future<void> _restore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      _preferences = preferences;
      if (_explicitChoice) {
        await preferences.setString(_preference, _mode.name);
        return;
      }
      final saved = preferences.getString(_preference);
      final mode = saved == 'dark' ? ThemeMode.dark :
          saved == 'light' ? ThemeMode.light : ThemeMode.system;
      if (mode != _mode) setState(() => _mode = mode);
    } catch (_) {
      // The app remains usable even if local browser storage is unavailable.
    }
  }

  Future<void> _save() async {
    try {
      await _preferences?.setString(_preference, _mode.name);
    } catch (_) {
      // Theme is still applied for the current session.
    }
  }

  Future<void> _change(ThemeMode mode, Offset globalOrigin, bool reduceMotion) async {
    if (_busy || mode == _mode) return;
    _explicitChoice = true;
    setState(() => _busy = true);
    ui.Image? frame;
    try {
      if (!reduceMotion) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        final object = _boundaryKey.currentContext?.findRenderObject();
        if (object is RenderRepaintBoundary && object.hasSize &&
            object.size.width > 0 && object.size.height > 0) {
          _origin = object.globalToLocal(globalOrigin);
          // Cap temporary texture allocation (~8 MB RGBA before renderer overhead).
          final ratio = math.min(1.25, math.sqrt(2000000 /
              (object.size.width * object.size.height)));
          try {
            frame = await object.toImage(pixelRatio: ratio);
          } catch (_) {
            // Unsupported renderers use the normal instantaneous theme change.
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _mode = mode;
        _previousFrame = frame;
      });
      if (frame != null) {
        await _wipe.forward(from: 0).orCancel;
      }
    } catch (_) {
      // If a renderer or ticker fails, still apply the requested theme.
      if (mounted) setState(() => _mode = mode);
    } finally {
      if (mounted) {
        setState(() {
          _previousFrame = null;
          _busy = false;
        });
        if (frame != null) {
          final old = frame;
          // Do not dispose while RawImage is still painting the last frame.
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
        await _save();
      } else if (frame != null && !identical(frame, _previousFrame)) {
        frame.dispose();
      }
    }
  }

  @override
  void dispose() {
    _wipe.dispose();
    _previousFrame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KhulasaAppearance(
      mode: _mode, busy: _busy, change: _change,
      child: Stack(
        alignment: Alignment.topLeft,
        fit: StackFit.expand,
        children: [
          AbsorbPointer(absorbing: _busy, child: RepaintBoundary(
            key: _boundaryKey, child: widget.builder(context, _mode))),
          if (_previousFrame != null)
            Positioned.fill(
              child: ExcludeSemantics(
                child: AbsorbPointer(
                  child: ClipPath(
                    clipper: _OldThemeClipper(_wipe, _origin),
                    child: RawImage(image: _previousFrame, fit: BoxFit.fill),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OldThemeClipper extends CustomClipper<Path> {
  final Animation<double> animation;
  final Offset origin;
  _OldThemeClipper(this.animation, this.origin) : super(reclip: animation);

  @override
  Path getClip(Size size) {
    final radius = <Offset>[Offset.zero, Offset(size.width, 0),
      Offset(0, size.height), Offset(size.width, size.height)]
      .map((corner) => (corner - origin).distance).reduce(math.max);
    final progress = Curves.easeInOutCubic.transform(animation.value);
    return Path()..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius * progress));
  }

  @override
  bool shouldReclip(_OldThemeClipper oldClipper) => origin != oldClipper.origin || animation != oldClipper.animation;
}

/// A compact squash transition; long press restores the device preference.
class KhulasaThemeToggle extends StatefulWidget {
  const KhulasaThemeToggle({super.key});
  @override
  State<KhulasaThemeToggle> createState() => _KhulasaThemeToggleState();
}

class _KhulasaThemeToggleState extends State<KhulasaThemeToggle> {
  bool _pressed = false;
  void _change(KhulasaAppearance appearance, ThemeMode mode) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    appearance.change(mode, box.localToGlobal(box.size.center(Offset.zero)),
      MediaQuery.disableAnimationsOf(context));
  }
  @override
  Widget build(BuildContext context) {
    final appearance = KhulasaAppearance.maybeOf(context);
    if (appearance == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Tooltip(
      message: dark ? 'الوضع الفاتح — مطولًا: حسب الجهاز' : 'الوضع الداكن — مطولًا: حسب الجهاز',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: _pressed && !reduced ? 1.0 : 0.0),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Transform.scale(
          scaleX: 1 + .06 * value, scaleY: 1 - .16 * value, child: child),
        child: Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.colorScheme.outline)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onHighlightChanged: (value) { if (mounted) setState(() => _pressed = value); },
            onTap: appearance.busy ? null : () => _change(appearance, dark ? ThemeMode.light : ThemeMode.dark),
            onLongPress: appearance.busy ? null : () => _change(appearance, ThemeMode.system),
            child: SizedBox(width: 48, height: 48, child: Center(
              child: AnimatedSwitcher(
                duration: reduced ? Duration.zero : const Duration(milliseconds: 210),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation, child: FadeTransition(opacity: animation, child: child)),
                child: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  key: ValueKey(dark), color: theme.colorScheme.onSurface, size: 22),
              ),
            )),
          ),
        ),
      ),
    );
  }
}

/// Small pointer attraction; the original button owns focus, semantics and action.
class KhulasaMagnetic extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const KhulasaMagnetic({super.key, required this.child, this.enabled = true});
  @override
  State<KhulasaMagnetic> createState() => _KhulasaMagneticState();
}

class _KhulasaMagneticState extends State<KhulasaMagnetic> {
  Offset _offset = Offset.zero;
  bool _down = false;
  void _reset() { if (mounted) setState(() { _offset = Offset.zero; _down = false; }); }
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final active = widget.enabled && !reduced;
    return MouseRegion(
      onHover: active ? (event) {
        final object = context.findRenderObject();
        if (object is! RenderBox || !object.hasSize) return;
        final delta = event.localPosition - object.size.center(Offset.zero);
        setState(() => _offset = Offset((delta.dx * .13).clamp(-6.0, 6.0).toDouble(),
          (delta.dy * .13).clamp(-5.0, 5.0).toDouble()));
      } : null,
      onExit: (_) => _reset(),
      child: Listener(
        onPointerDown: active ? (_) => setState(() => _down = true) : null,
        onPointerUp: (_) => _reset(), onPointerCancel: (_) => _reset(),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(begin: Offset.zero, end: active ? _offset : Offset.zero),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          builder: (context, offset, child) => Transform.translate(
            offset: offset, transformHitTests: false,
            child: AnimatedScale(scale: active && _down ? .96 : 1,
              duration: reduced ? Duration.zero : const Duration(milliseconds: 120),
              child: child)),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Only present during real data loading, with one ticker per placeholder group.
class KhulasaSkeleton extends StatefulWidget {
  final int columns;
  final int count;
  final double cardHeight;
  const KhulasaSkeleton({super.key, this.columns = 1, this.count = 3, this.cardHeight = 112});
  @override
  State<KhulasaSkeleton> createState() => _KhulasaSkeletonState();
}

class _KhulasaSkeletonState extends State<KhulasaSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 850));
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }
  @override
  void dispose() { _pulse.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget bar(double fraction, double height) => FractionallySizedBox(
      widthFactor: fraction, alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(decoration: BoxDecoration(color: scheme.onSurface.withAlpha(28),
        borderRadius: BorderRadius.circular(5)), child: SizedBox(height: height)));
    return Semantics(label: 'جارٍ التحميل', liveRegion: true,
      child: ExcludeSemantics(child: LayoutBuilder(builder: (context, constraints) {
        final maxWidth = constraints.hasBoundedWidth ? constraints.maxWidth : 320.0;
        final columns = math.max(1, math.min(widget.columns, (maxWidth / 110).floor()));
        final width = (maxWidth - (columns - 1) * 12) / columns;
        return AnimatedBuilder(animation: _pulse,
          builder: (context, child) => Opacity(opacity: .6 + .4 * _pulse.value, child: child),
          child: Wrap(spacing: 12, runSpacing: 12, children: List.generate(widget.count, (_) =>
            SizedBox(width: width, height: widget.cardHeight,
              child: Card(child: Padding(padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [bar(.36, 14), bar(.88, 12), bar(.56, 10)])))),
          )),
        );
      })),
    );
  }
}

/// Handoff to actual data, without delaying the network result or user action.
class KhulasaReveal extends StatelessWidget {
  final Widget child;
  const KhulasaReveal({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(opacity: .2 + .8 * value,
        child: Transform.translate(offset: Offset(0, (1 - value) * 6), child: child)),
      child: child,
    );
  }
}

// ======================================================
// Hold to Confirm
// ======================================================

class KhulasaHoldToConfirm extends StatefulWidget {
  final String label;
  final VoidCallback? onConfirm;

  const KhulasaHoldToConfirm({
    super.key,
    required this.label,
    required this.onConfirm,
  });

  @override
  State<KhulasaHoldToConfirm> createState() =>
      _KhulasaHoldToConfirmState();
}

class _KhulasaHoldToConfirmState
    extends State<KhulasaHoldToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress =
      AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    animationBehavior: AnimationBehavior.preserve,
  );

  int? _pointer;
  Offset _start = Offset.zero;

  void _reset() {
    _pointer = null;
    _progress.reset();
  }

  @override
  void didUpdateWidget(KhulasaHoldToConfirm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.onConfirm == null && _pointer != null) {
      _reset();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onConfirm != null;
    final reduced = MediaQuery.disableAnimationsOf(context);

    return KhulasaMagnetic(
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.label,
        onTap: widget.onConfirm,
        excludeSemantics: true,
        child: MouseRegion(
          cursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: Listener(
            behavior: HitTestBehavior.opaque,

            onPointerDown: (event) {
              if (!enabled ||
                  _pointer != null ||
                  event.buttons != 1) {
                return;
              }

              _pointer = event.pointer;
              _start = event.position;

              _progress.forward(from: 0);
            },

            onPointerMove: (event) {
              if (_pointer != event.pointer) return;

              final box =
                  context.findRenderObject() as RenderBox;

              final inside = (Offset.zero & box.size)
                  .contains(event.localPosition);

              final moved =
                  (event.position - _start).distance > 18;

              if (!inside || moved) {
                _reset();
              }
            },

            onPointerCancel: (event) {
              if (_pointer == event.pointer) {
                _reset();
              }
            },

            onPointerUp: (event) {
              if (_pointer != event.pointer) return;

              final completed = _progress.isCompleted;

              _reset();

              if (completed) {
                widget.onConfirm?.call();
              }
            },

            child: IgnorePointer(
              child: FilledButton(
                onPressed: widget.onConfirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (context, child) {
                    final completed = _progress.isCompleted;

                    return Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 23,
                          child: completed
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 23,
                                )
                              : _progress.value == 0 ||
                                      reduced
                                  ? const Icon(
                                      Icons.touch_app_outlined,
                                      size: 22,
                                    )
                                  : CircularProgressIndicator(
                                      value: _progress.value,
                                      color: _accent,
                                      strokeWidth: 3,
                                    ),
                        ),

                        const SizedBox(width: 10),

                        Flexible(
                          child: Text(
                            !enabled
                                ? 'جارٍ المتابعة…'
                                : completed
                                    ? 'أفلت للتأكيد'
                                    : widget.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// Toggle Squash
// ======================================================

class KhulasaToggleSquash extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const KhulasaToggleSquash({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final target = value ? 1.0 : 0.0;

    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: target,
        end: target,
      ),

      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),

      builder: (context, progress, child) {
        final squash = math.sin(progress * math.pi);

        return Transform.scale(
          scaleX: 1 + (.08 * squash),
          scaleY: 1 - (.15 * squash),
          child: child,
        );
      },

      child: Switch(
        value: value,
        onChanged: onChanged,
        activeTrackColor: _accent,
        activeThumbColor: const Color(0xFF141414),
      ),
    );
  }
}
