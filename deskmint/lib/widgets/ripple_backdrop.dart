import 'dart:math' as math;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../theme/ypm_theme.dart';

class _WakeRipple {
  final Offset origin;
  double radius;
  double strength;
  _WakeRipple(this.origin)
      : radius = 8.0,
        strength = 1.0;
}

/// 复刻 agy-claude-studio 的 ASCII Ripple Sea（字符波纹海）
/// - 字符按波高连续演进：· -> : -> - -> ~ -> + -> * -> #
/// - 鼠标划过激起双波干涉涟漪，停止移动约 1.2s 后自动停帧进入 0fps 休眠
class InteractiveRippleBackdrop extends StatefulWidget {
  final bool enabled;
  final Widget child;

  const InteractiveRippleBackdrop({
    super.key,
    required this.enabled,
    required this.child,
  });

  @override
  State<InteractiveRippleBackdrop> createState() => _InteractiveRippleBackdropState();
}

class _InteractiveRippleBackdropState extends State<InteractiveRippleBackdrop>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_WakeRipple> _ripples = [];
  Offset? _cursor;
  Offset? _lastSpawn;
  double _phase = 0.0;
  double _activity = 0.0;
  Duration _lastElapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  void _wake() {
    if (!widget.enabled) return;
    _activity = 1.0;
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onHover(Offset pos) {
    if (!widget.enabled) return;
    _cursor = pos;
    if (_lastSpawn == null || (pos - _lastSpawn!).distance >= 36.0) {
      _lastSpawn = pos;
      _ripples.add(_WakeRipple(pos));
      if (_ripples.length > 6) _ripples.removeAt(0);
    }
    _wake();
  }

  void _onExit() {
    _cursor = null;
    _lastSpawn = null;
    _wake();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    _phase += dt * 2.4;

    for (final r in _ripples) {
      r.radius += 210.0 * dt;
      r.strength = (r.strength - 0.95 * dt).clamp(0.0, 1.0);
    }
    _ripples.removeWhere((r) => r.strength <= 0.01);

    _activity = (_activity - 0.82 * dt).clamp(0.0, 1.0);
    if (_ripples.isEmpty && _activity <= 0.01) {
      _ticker.stop(); // 1.2s 空闲自动进入 0fps 休眠
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = YpmThemeScope.of(context);
    if (!widget.enabled) return widget.child;

    return MouseRegion(
      opaque: false,
      onHover: (e) => _onHover(e.localPosition),
      onExit: (_) => _onExit(),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _AsciiRippleSeaPainter(
            cursor: _cursor,
            phase: _phase,
            activity: _activity,
            ripples: _ripples,
            accent: theme.accentColor,
            ink: theme.ink,
            dark: theme.dark,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _AsciiRippleSeaPainter extends CustomPainter {
  final Offset? cursor;
  final double phase;
  final double activity;
  final List<_WakeRipple> ripples;
  final Color accent;
  final Color ink;
  final bool dark;

  static const _glyphs = ['·', ':', '-', '~', '+', '*', '#'];

  _AsciiRippleSeaPainter({
    required this.cursor,
    required this.phase,
    required this.activity,
    required this.ripples,
    required this.accent,
    required this.ink,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stepX = 18.0;
    const stepY = 20.0;
    final tp = TextPainter(textDirection: TextDirection.ltr);

    for (double y = 10; y < size.height; y += stepY) {
      // 地平线海面权重：底部 55% 区域自然形成柔和字符海
      final horizonWeight = ((y / size.height) - 0.28).clamp(0.0, 1.0);
      for (double x = 10; x < size.width; x += stepX) {
        // 基础双波干涉海浪
        final swell = (math.sin(x * 0.018 + phase) + math.cos(y * 0.024 - phase * 0.8)) * 0.5;
        double energy = (swell * 0.5 + 0.5) * 0.34 * horizonWeight;

        // 鼠标近场涟漪扰动
        if (cursor != null && activity > 0.01) {
          final d = (Offset(x, y) - cursor!).distance;
          if (d < 170.0) {
            final t = 1.0 - d / 170.0;
            final wave = 0.5 + 0.5 * math.sin(d * 0.075 - phase * 3.0);
            energy += t * t * wave * activity * 0.85;
          }
        }

        // 扩散尾迹波环
        for (final r in ripples) {
          final band = ((Offset(x, y) - r.origin).distance - r.radius).abs();
          if (band < 48.0) {
            energy += (1.0 - band / 48.0) * r.strength * 0.72;
          }
        }

        if (energy < 0.06) continue;
        final clamped = energy.clamp(0.0, 1.0);
        final idx = (clamped * (_glyphs.length - 1)).round().clamp(0, _glyphs.length - 1);
        final color = clamped > 0.32
            ? accent.withValues(alpha: (dark ? 0.52 : 0.42) * clamped)
            : ink.withValues(alpha: (dark ? 0.14 : 0.16) * clamped);

        tp.text = TextSpan(
          text: _glyphs[idx],
          style: TextStyle(
            fontFamily: 'Consolas',
            fontSize: 11.5,
            fontWeight: clamped > 0.55 ? FontWeight.w700 : FontWeight.w400,
            color: color,
          ),
        );
        tp.layout();
        tp.paint(canvas, Offset(x, y - clamped * 3.2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AsciiRippleSeaPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.activity != activity ||
      oldDelegate.cursor != cursor ||
      oldDelegate.accent != accent;
}
