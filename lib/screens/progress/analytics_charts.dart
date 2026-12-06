import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'progress_analytics.dart';

/// A plain bar chart for the Analytics page.
///
/// One bar per bucket, an optional dashed goal line, and a faint track where a
/// bucket has no records at all, so a missing day never reads as a real zero.
/// Bars fill from the reading direction: the oldest bucket starts on the left in
/// English and on the right in Arabic.
class AnalyticsBarChart extends StatelessWidget {
  const AnalyticsBarChart({
    super.key,
    required this.buckets,
    required this.color,
    required this.isArabic,
    this.goalValue,
    this.goalLabel,
    this.maxLabel,
    this.height = 96,
    this.emptyTrackColor = const Color(0xFFEFF3FB),
  });

  final List<AnalyticsBucket> buckets;
  final Color color;
  final bool isArabic;

  /// Drawn as a dashed line across the chart when it is positive.
  final double? goalValue;

  /// Sits at the end of the caption row, e.g. "الهدف 2.5 لتر".
  final String? goalLabel;

  /// Sits at the start of the caption row, e.g. "أعلى يوم 2,300".
  final String? maxLabel;

  final double height;
  final Color emptyTrackColor;

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) return const SizedBox.shrink();

    double maxValue = 0;
    for (final bucket in buckets) {
      if (bucket.hasData && bucket.value > maxValue) maxValue = bucket.value;
    }
    final goal = goalValue;
    if (goal != null && goal > maxValue) maxValue = goal;

    final List<String> labels;
    if (buckets.length <= 8) {
      labels = buckets.map((bucket) => '${bucket.start.day}').toList();
    } else {
      labels = <String>[
        '${buckets.first.start.day}',
        '${buckets[buckets.length ~/ 2].start.day}',
        '${buckets.last.start.day}',
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (maxLabel != null || goalLabel != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 6),
            child: Row(
              children: <Widget>[
                if (maxLabel != null)
                  Expanded(
                    child: Text(
                      maxLabel!,
                      style: const TextStyle(
                        color: Color(0xFF68748B),
                        fontSize: 9.5,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (goalLabel != null)
                  Text(
                    goalLabel!,
                    style: const TextStyle(
                      color: Color(0xFF68748B),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _AnalyticsBarPainter(
              buckets: buckets,
              color: color,
              goalValue: goalValue,
              maxValue: maxValue,
              isArabic: isArabic,
              emptyTrackColor: emptyTrackColor,
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (labels.length == buckets.length)
          Row(
            children: <Widget>[
              for (final label in labels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF8A97AF),
                      fontSize: 9,
                    ),
                  ),
                ),
            ],
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (final label in labels)
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF8A97AF),
                    fontSize: 9,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _AnalyticsBarPainter extends CustomPainter {
  _AnalyticsBarPainter({
    required this.buckets,
    required this.color,
    required this.goalValue,
    required this.maxValue,
    required this.isArabic,
    required this.emptyTrackColor,
  });

  final List<AnalyticsBucket> buckets;
  final Color color;
  final double? goalValue;
  final double maxValue;
  final bool isArabic;
  final Color emptyTrackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || maxValue <= 0 || size.width <= 0) return;

    final slot = size.width / buckets.length;
    final barWidth = math.min(slot * 0.58, 16.0);
    final barPaint = Paint()..color = color;
    final emptyPaint = Paint()..color = emptyTrackColor;

    for (int index = 0; index < buckets.length; index++) {
      final bucket = buckets[index];
      final centerX = isArabic
          ? size.width - (index + 0.5) * slot
          : (index + 0.5) * slot;
      final left = centerX - barWidth / 2;

      if (!bucket.hasData) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, size.height - 3, barWidth, 3),
            const Radius.circular(1.5),
          ),
          emptyPaint,
        );
        continue;
      }

      final ratio = (bucket.value / maxValue).clamp(0.0, 1.0);
      final barHeight = math.max(3.0, ratio * (size.height - 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - barHeight, barWidth, barHeight),
          Radius.circular(math.min(5, barWidth / 2)),
        ),
        barPaint,
      );
    }

    final goal = goalValue;
    if (goal != null && goal > 0) {
      final y =
          size.height -
          (goal / maxValue).clamp(0.0, 1.0) * (size.height - 2);
      final dashPaint = Paint()
        ..color = const Color(0xFFB9C6E4)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, size.width), y),
          dashPaint,
        );
        x += 8;
      }
    }
  }

  @override
  bool shouldRepaint(_AnalyticsBarPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.color != color ||
      oldDelegate.goalValue != goalValue ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.isArabic != isArabic;
}
