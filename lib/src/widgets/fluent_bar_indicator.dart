import 'dart:math' as math;

import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/rendering.dart';

/// A progress ring or line of a bar.
///
/// With a [value] it is drawn as is; with `null` it moves without end.
abstract class FluentBarIndicator extends StatefulWidget {
  /// The progress from 0 to 1; `null` when it is not known.
  final double? value;

  /// The color of the progress.
  final Color color;

  /// Creates an indicator.
  const FluentBarIndicator({super.key, required this.value, required this.color});
}

abstract class _FluentBarIndicatorState<W extends FluentBarIndicator> extends State<W> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// How long one turn of the endless animation takes.
  Duration get _period;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _period);
    _sync();
  }

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    if (widget.value == null) {
      if (!_controller.isAnimating) unawaited(_controller.repeat());
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  Widget _paint(BuildContext context, double time);

  @override
  Widget build(BuildContext context) => _IndicatorSemantics(
    value: widget.value,
    textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
    child: widget.value == null ? AnimatedBuilder(animation: _controller, builder: (BuildContext context, Widget? child) => _paint(context, _controller.value)) : _paint(context, 0),
  );
}

/// A progress ring.
class FluentBarRingIndicator extends FluentBarIndicator {
  /// The color of the whole ring under the progress; `null` draws none.
  final Color? trackColor;

  /// The thickness of the ring.
  final double strokeWidth;

  /// Creates a ring.
  const FluentBarRingIndicator({super.key, super.value, required super.color, required this.strokeWidth, this.trackColor});

  @override
  State<FluentBarRingIndicator> createState() => _FluentBarRingIndicatorState();
}

class _FluentBarRingIndicatorState extends _FluentBarIndicatorState<FluentBarRingIndicator> {
  static const int _pathMs = 1333;
  static const int _turnMs = 2222;

  // The two motions have different periods; together they repeat only after a long time.
  static const SawTooth _path = SawTooth(_turnMs);
  static const SawTooth _turn = SawTooth(_pathMs);
  static const Interval _head = Interval(0.0, 0.5, curve: Curves.fastOutSlowIn);
  static const Interval _tail = Interval(0.5, 1.0, curve: Curves.fastOutSlowIn);

  @override
  Duration get _period => const Duration(milliseconds: _pathMs * _turnMs);

  @override
  Widget _paint(BuildContext context, double time) {
    final double path = _path.transform(time);
    final double? value = widget.value;
    final double start = value != null ? -math.pi / 2 : -math.pi / 2 + _tail.transform(path) * 3 / 2 * math.pi + _turn.transform(time) * 2 * math.pi + path * math.pi / 2;
    final double sweep = value != null ? value.clamp(0.0, 1.0) * _RingPainter.fullSweep : math.max((_head.transform(path) - _tail.transform(path)) * 3 / 2 * math.pi, 0.001);

    return CustomPaint(
      painter: _RingPainter(start: start, sweep: sweep, color: widget.color, trackColor: widget.trackColor, strokeWidth: widget.strokeWidth, cap: value == null ? StrokeCap.square : StrokeCap.butt),
      child: const SizedBox.expand(),
    );
  }
}

class _RingPainter extends CustomPainter {
  /// A full turn draws nothing, so it stops just short of it.
  static const double fullSweep = math.pi * 2 - 0.001;

  final double start;
  final double sweep;
  final Color color;
  final Color? trackColor;
  final double strokeWidth;
  final StrokeCap cap;

  const _RingPainter({required this.start, required this.sweep, required this.color, required this.trackColor, required this.strokeWidth, required this.cap});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final Color? track = trackColor;
    if (track != null) {
      canvas.drawArc(
        rect,
        0,
        fullSweep,
        false,
        paint
          ..color = track
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      paint
        ..color = color
        ..strokeCap = cap,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      start != oldDelegate.start ||
      sweep != oldDelegate.sweep ||
      color != oldDelegate.color ||
      trackColor != oldDelegate.trackColor ||
      strokeWidth != oldDelegate.strokeWidth ||
      cap != oldDelegate.cap;
}

/// A progress line.
class FluentBarLineIndicator extends FluentBarIndicator {
  /// The color of the whole line under the progress.
  final Color trackColor;

  /// The thickness of the line.
  final double minHeight;

  /// The rounding of the line.
  final BorderRadius? borderRadius;

  /// Creates a line.
  const FluentBarLineIndicator({super.key, super.value, required super.color, required this.trackColor, required this.minHeight, this.borderRadius});

  @override
  State<FluentBarLineIndicator> createState() => _FluentBarLineIndicatorState();
}

class _FluentBarLineIndicatorState extends _FluentBarIndicatorState<FluentBarLineIndicator> {
  static const int _periodMs = 1800;

  // Two segments run one after another; each has a head and a tail with their own curves.
  static const Interval _firstHead = Interval(0, 750 / _periodMs, curve: Cubic(0.2, 0.0, 0.8, 1.0));
  static const Interval _firstTail = Interval(333 / _periodMs, (333 + 750) / _periodMs, curve: Cubic(0.4, 0.0, 1.0, 1.0));
  static const Interval _secondHead = Interval(1000 / _periodMs, (1000 + 567) / _periodMs, curve: Cubic(0.0, 0.0, 0.65, 1.0));
  static const Interval _secondTail = Interval(1267 / _periodMs, (1267 + 533) / _periodMs, curve: Cubic(0.10, 0.0, 0.45, 1.0));

  @override
  Duration get _period => const Duration(milliseconds: _periodMs);

  @override
  Widget _paint(BuildContext context, double time) {
    final double? value = widget.value;
    final BorderRadius? borderRadius = widget.borderRadius;
    final Widget line = ConstrainedBox(
      constraints: BoxConstraints(minWidth: double.infinity, minHeight: widget.minHeight),
      child: CustomPaint(
        painter: _LinePainter(
          first: value != null ? (0, value.clamp(0.0, 1.0)) : (_firstTail.transform(time), _firstHead.transform(time)),
          second: value != null ? (0, 0) : (_secondTail.transform(time), _secondHead.transform(time)),
          color: widget.color,
          trackColor: widget.trackColor,
          borderRadius: borderRadius,
          textDirection: Directionality.of(context),
        ),
      ),
    );
    return value == null && borderRadius != null ? ClipRRect(borderRadius: borderRadius, child: line) : line;
  }
}

class _LinePainter extends CustomPainter {
  final (double, double) first;
  final (double, double) second;
  final Color color;
  final Color trackColor;
  final BorderRadius? borderRadius;
  final TextDirection textDirection;

  const _LinePainter({required this.first, required this.second, required this.color, required this.trackColor, required this.borderRadius, required this.textDirection});

  @override
  void paint(Canvas canvas, Size size) {
    _draw(canvas, size, (0, 1), trackColor);
    _draw(canvas, size, first, color);
    _draw(canvas, size, second, color);
  }

  void _draw(Canvas canvas, Size size, (double, double) segment, Color color) {
    final (double start, double end) = segment;
    if (end <= start) return;
    final bool isLtr = textDirection == TextDirection.ltr;
    final Rect rect = Rect.fromLTRB((isLtr ? start : 1 - end) * size.width, 0, (isLtr ? end : 1 - start) * size.width, size.height);
    final Paint paint = Paint()..color = color;
    final BorderRadius? radius = borderRadius;
    if (radius == null) {
      canvas.drawRect(rect, paint);
    } else {
      canvas.drawRRect(radius.toRRect(rect), paint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      first != oldDelegate.first ||
      second != oldDelegate.second ||
      color != oldDelegate.color ||
      trackColor != oldDelegate.trackColor ||
      borderRadius != oldDelegate.borderRadius ||
      textDirection != oldDelegate.textDirection;
}

/// Tells a screen reader about the progress.
class _IndicatorSemantics extends SingleChildRenderObjectWidget {
  final double? value;
  final TextDirection textDirection;

  const _IndicatorSemantics({required this.value, required this.textDirection, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderIndicatorSemantics(value: value, textDirection: textDirection);

  @override
  void updateRenderObject(BuildContext context, _RenderIndicatorSemantics renderObject) => renderObject.update(value: value, textDirection: textDirection);
}

class _RenderIndicatorSemantics extends RenderProxyBox {
  /// Progress roles came to Flutter together with the bounds they need; the minimum supported version has neither.
  static bool _hasRoles = true;

  double? _value;
  TextDirection _textDirection;

  _RenderIndicatorSemantics({required double? value, required TextDirection textDirection}) : _value = value, _textDirection = textDirection;

  void update({required double? value, required TextDirection textDirection}) {
    if (_percent(value) == _percent(_value) && textDirection == _textDirection) return;
    _value = value;
    _textDirection = textDirection;
    markNeedsSemanticsUpdate();
  }

  static int? _percent(double? value) => value == null ? null : (value.clamp(0.0, 1.0) * 100).round();

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    final int? percent = _percent(_value);
    config.textDirection = _textDirection;
    if (percent != null) config.value = '$percent%';
    if (!_hasRoles) return;

    try {
      final dynamic bounds = config;
      if (percent == null) {
        // ignore: avoid_dynamic_calls
        bounds.minValue;
        config.role = SemanticsRole.loadingSpinner;
      } else {
        // ignore: avoid_dynamic_calls
        bounds.minValue = '0';
        // ignore: avoid_dynamic_calls
        bounds.maxValue = '100';
        config
          ..value = '$percent'
          ..role = SemanticsRole.progressBar;
      }
    } on NoSuchMethodError {
      _hasRoles = false;
    }
  }
}
