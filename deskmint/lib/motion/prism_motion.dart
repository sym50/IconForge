import 'dart:async';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// 四档阻尼弹簧动效曲线（Obsidian Prism + FlClash 联合调校）
class PrismSprings {
  static const snappy = SpringDescription(mass: 1.0, stiffness: 520.0, damping: 32.0);
  static const fluid = SpringDescription(mass: 1.0, stiffness: 360.0, damping: 29.0);
  static const gentle = SpringDescription(mass: 1.0, stiffness: 180.0, damping: 22.0);
  static const detent = SpringDescription(mass: 0.9, stiffness: 640.0, damping: 26.0);

  /// FlClash AnchoredPopupRoute 同款高响应弹簧（stiffness 400, damping ratio ~0.754）
  static const popup = SpringDescription(mass: 1.0, stiffness: 400.0, damping: 30.16);

  static const Curve fluidCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve detentCurve = Cubic(0.18, 1.18, 0.32, 1.0);
}

/// 移植自 FlClash 的 ArrivingSimulation：
/// 弹簧一抵达目标边界立刻判定结束，彻底消除尾震期间拦截点击的问题，连点切页极度跟手。
class ArrivingSimulation extends Simulation {
  final SpringSimulation _inner;
  final double start;
  final double end;
  final bool _increasing;

  ArrivingSimulation(
    SpringDescription spring,
    this.start,
    this.end,
    double velocity,
  )   : _inner = SpringSimulation(spring, start, end, velocity),
        _increasing = end >= start;

  @override
  double x(double time) {
    final val = _inner.x(time);
    if (_increasing && val >= end) return end;
    if (!_increasing && val <= end) return end;
    return val;
  }

  @override
  double dx(double time) => isDone(time) ? 0.0 : _inner.dx(time);

  @override
  bool isDone(double time) {
    if (_inner.isDone(time)) return true;
    final val = _inner.x(time);
    return _increasing ? val >= end : val <= end;
  }
}

/// 1.2 秒空闲自动进入 0fps 物理休眠控制器
class IdleSleepController extends ChangeNotifier {
  final Duration timeout;
  Timer? _timer;
  bool _sleeping = false;

  IdleSleepController({this.timeout = const Duration(milliseconds: 1200)}) {
    _arm();
  }

  bool get isSleeping => _sleeping;

  void wake() {
    if (_sleeping) {
      _sleeping = false;
      notifyListeners();
    }
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(timeout, () {
      if (!_sleeping) {
        _sleeping = true;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
