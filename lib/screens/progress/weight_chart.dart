part of 'weight_tracking_screen.dart';

/// One point on the weight line.
class WeightChartPoint {
  const WeightChartPoint({required this.date, required this.kg});

  final DateTime date;
  final double kg;
}

class _Bounds {
  const _Bounds(this.min, this.max, this.ticks);

  final double min;
  final double max;

  /// The round weights the grid lines and the side labels sit on.
  final List<double> ticks;

  double get span => max - min;
}

/// Round steps a weight can be read off an axis at, smallest first.
const List<double> _tickSteps = <double>[5, 2.5, 2, 1, 0.5, 10, 20, 25, 50];

/// Picks the round values between [min] and [max] that make a few readable
/// ticks: 75, 80, 85 rather than 74.5, 80.15, 85.8.
List<double> _roundTicks(double min, double max) {
  for (final step in _tickSteps) {
    final first = (min / step).ceil() * step;
    final ticks = <double>[];
    for (double value = first; value <= max + 1e-9; value += step) {
      ticks.add(double.parse(value.toStringAsFixed(2)));
    }
    if (ticks.length >= 3 && ticks.length <= 5) return ticks;
  }
  return <double>[min, (min + max) / 2, max];
}

class _ChartGeometry {
  const _ChartGeometry({
    required this.plot,
    required this.bounds,
    required this.count,
    required this.mirrored,
  });

  final Rect plot;
  final _Bounds bounds;
  final int count;

  /// Arabic reads right to left, so the oldest measurement sits on the right
  /// and time runs toward the left.
  final bool mirrored;

  double x(int index) {
    if (count <= 1) return plot.center.dx;
    final ratio = index / (count - 1);
    return mirrored
        ? plot.right - plot.width * ratio
        : plot.left + plot.width * ratio;
  }

  double y(double kg) {
    final ratio = (kg - bounds.min) / bounds.span;
    return plot.bottom - ratio * plot.height;
  }
}

/// A line chart drawn with a CustomPainter so it stays inside the app's own
/// palette and needs no chart package.
class WeightTrendChart extends StatefulWidget {
  const WeightTrendChart({
    super.key,
    required this.points,
    required this.isArabic,
    this.targetKg,
  });

  final List<WeightChartPoint> points;
  final bool isArabic;
  final double? targetKg;

  @override
  State<WeightTrendChart> createState() => _WeightTrendChartState();
}

class _WeightTrendChartState extends State<WeightTrendChart> {
  static const double _height = 196;
  static const double _topPadding = 18;
  static const double _bottomPadding = 26;
  static const double _sidePadding = 6;
  static const double _axisLabelWidth = 30;

  /// Space kept for the weight labels on one side. The same space is kept on
  /// both sides, so the line ends the same distance from either edge instead
  /// of running into the one without labels.
  static const double _axisGutter = _axisLabelWidth + 4;

  int? _selected;

  _Bounds _bounds() {
    final values = <double>[
      for (final point in widget.points) point.kg,
      if (widget.targetKg != null) widget.targetKg!,
    ];
    var min = values.reduce(math.min);
    var max = values.reduce(math.max);
    if ((max - min).abs() < 0.8) {
      min -= 0.5;
      max += 0.5;
    }
    final padding = (max - min) * 0.18;
    final low = min - padding;
    final high = max + padding;
    return _Bounds(low, high, _roundTicks(low, high));
  }

  void _selectNearest(double dx, _ChartGeometry geometry) {
    var nearest = 0;
    var best = double.infinity;
    for (int i = 0; i < widget.points.length; i++) {
      final distance = (geometry.x(i) - dx).abs();
      if (distance < best) {
        best = distance;
        nearest = i;
      }
    }
    setState(() => _selected = nearest);
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _bounds();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final width = constraints.maxWidth;
        final plot = Rect.fromLTRB(
          _sidePadding + _axisGutter,
          _topPadding,
          width - _sidePadding - _axisGutter,
          _height - _bottomPadding,
        );
        final geometry = _ChartGeometry(
          plot: plot,
          bounds: bounds,
          count: widget.points.length,
          mirrored: widget.isArabic,
        );
        final selected = _selected;
        final tooltipWidth = 132.0;
        final tooltipLeft = selected == null
            ? 0.0
            : (geometry.x(selected) - tooltipWidth / 2)
                  .clamp(0.0, math.max(0.0, width - tooltipWidth))
                  .toDouble();
        final tooltipTop = selected == null
            ? 0.0
            : (geometry.y(widget.points[selected].kg) - 52)
                  .clamp(0.0, _height - 52)
                  .toDouble();

        return SizedBox(
          height: _height,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) =>
                _selectNearest(details.localPosition.dx, geometry),
            onHorizontalDragUpdate: (details) =>
                _selectNearest(details.localPosition.dx, geometry),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WeightChartPainter(
                      points: widget.points,
                      geometry: geometry,
                      isArabic: widget.isArabic,
                      selected: selected,
                      targetKg: widget.targetKg,
                      fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                    ),
                  ),
                ),
                if (selected != null)
                  Positioned(
                    left: tooltipLeft,
                    top: tooltipTop,
                    width: tooltipWidth,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: appPalette.text,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              weightFormatShortDate(
                                widget.points[selected].date,
                                isArabic: widget.isArabic,
                              ),
                              style: TextStyle(
                                color: appPalette.muted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${appWeightValue(widget.points[selected].kg)} '
                              '${appWeightUnitLabel(isArabic: widget.isArabic)}',
                              style: TextStyle(
                                color: appPalette.onPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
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
      },
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter({
    required this.points,
    required this.geometry,
    required this.isArabic,
    required this.selected,
    required this.targetKg,
    required this.fontFamily,
  });

  final List<WeightChartPoint> points;
  final _ChartGeometry geometry;
  final bool isArabic;
  final int? selected;
  final double? targetKg;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrid(canvas, size);
    _paintTargetLine(canvas, size);
    _paintArea(canvas);
    _paintLine(canvas);
    _paintPoints(canvas);
    _paintAxisLabels(canvas, size);
  }

  /// Dotted lines in the muted text colour, so every line on the chart stays
  /// above the 3:1 a graphic needs instead of the pale tint it used to be.
  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = appPalette.muted
      ..strokeWidth = 1;
    const dot = 2.0;
    const gap = 3.0;
    for (final tick in geometry.bounds.ticks) {
      final y = geometry.y(tick);
      if (y < geometry.plot.top - 0.5 || y > geometry.plot.bottom + 0.5) {
        continue;
      }
      var x = geometry.plot.left;
      while (x < geometry.plot.right) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + dot, geometry.plot.right), y),
          paint,
        );
        x += dot + gap;
      }
    }
  }

  void _paintTargetLine(Canvas canvas, Size size) {
    final target = targetKg;
    if (target == null) return;
    final y = geometry.y(target);
    if (y < geometry.plot.top - 1 || y > geometry.plot.bottom + 1) return;
    final paint = Paint()
      ..color = appPalette.muted
      ..strokeWidth = 1.6;
    const dashWidth = 5.0;
    const dashGap = 4.0;
    var x = geometry.plot.left;
    while (x < geometry.plot.right) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dashWidth, geometry.plot.right), y),
        paint,
      );
      x += dashWidth + dashGap;
    }
    final label = TextPainter(
      text: TextSpan(
        text:
            '${isArabic ? 'الهدف' : 'Target'} '
            '${appWeightValue(target)}',
        style: TextStyle(
          color: appPalette.muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          fontFamily: fontFamily,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelX = isArabic
        ? geometry.plot.left + 2
        : geometry.plot.right - label.width - 2;
    label.paint(canvas, Offset(labelX, y - label.height - 1));
  }

  void _paintArea(Canvas canvas) {
    final path = _smoothPath();
    final area = Path.from(path)
      ..lineTo(geometry.x(points.length - 1), geometry.plot.bottom)
      ..lineTo(geometry.x(0), geometry.plot.bottom)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0x33245CFF), Color(0x00245CFF)],
      ).createShader(geometry.plot);
    canvas.drawPath(area, paint);
  }

  void _paintLine(Canvas canvas) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_smoothPath(), paint);
  }

  /// Quadratic curves through the midpoints keep the line smooth without
  /// overshooting below the real measurements.
  Path _smoothPath() {
    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final offset = Offset(geometry.x(i), geometry.y(points[i].kg));
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
        continue;
      }
      final previous = Offset(geometry.x(i - 1), geometry.y(points[i - 1].kg));
      final midpoint = Offset(
        (previous.dx + offset.dx) / 2,
        (previous.dy + offset.dy) / 2,
      );
      path.quadraticBezierTo(
        previous.dx,
        previous.dy,
        midpoint.dx,
        midpoint.dy,
      );
      if (i == points.length - 1) {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    return path;
  }

  void _paintPoints(Canvas canvas) {
    for (int i = 0; i < points.length; i++) {
      final center = Offset(geometry.x(i), geometry.y(points[i].kg));
      final isSelected = i == selected;
      final isNewest = i == points.length - 1;
      final radius = isSelected ? 5.0 : (isNewest ? 4.5 : 3.2);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = isNewest ? AppColors.primary : appPalette.surface,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _paintAxisLabels(Canvas canvas, Size size) {
    // Weight labels sit on the reading-end side: right for Arabic.
    final labelLeft = isArabic
        ? geometry.plot.right + 6
        : geometry.plot.left - _WeightTrendChartState._axisLabelWidth - 6;
    for (final tick in geometry.bounds.ticks) {
      final y = geometry.y(tick);
      if (y < geometry.plot.top - 0.5 || y > geometry.plot.bottom + 0.5) {
        continue;
      }
      final painter = TextPainter(
        text: TextSpan(
          text: appWeightValue(tick),
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(labelLeft, y - painter.height / 2));
    }

    final indices = points.length >= 3
        ? <int>[0, points.length ~/ 2, points.length - 1]
        : <int>[0, points.length - 1];
    for (final index in indices) {
      final painter = TextPainter(
        text: TextSpan(
          text: weightFormatShortDate(points[index].date, isArabic: isArabic),
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
            fontFamily: fontFamily,
          ),
        ),
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      // Every date sits centred under its own point; the plot keeps enough
      // room on both sides for the outer two to do that too.
      final x = (geometry.x(index) - painter.width / 2)
          .clamp(0.0, math.max(0.0, size.width - painter.width))
          .toDouble();
      painter.paint(canvas, Offset(x, geometry.plot.bottom + 7));
    }
  }

  @override
  bool shouldRepaint(_WeightChartPainter oldDelegate) => true;
}
