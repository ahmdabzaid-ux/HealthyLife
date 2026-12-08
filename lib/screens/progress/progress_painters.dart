part of 'progress_screen.dart';

enum _Period { week, month, threeMonths, custom }

/// Progress tab.
///
/// The overview reads the same local storage the Nutrition, Workouts, Water and
/// Sleep tabs write to, plus the weight measurements saved here. A metric with
/// no records shows a dash instead of a zero, and no number is estimated.
/// A bare sparkline for the current-weight card: no axes, no labels.
class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    var min = values.reduce(math.min);
    var max = values.reduce(math.max);
    if ((max - min).abs() < 0.2) {
      min -= 0.1;
      max += 0.1;
    }
    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y =
          size.height - (values[i] - min) / (max - min) * (size.height - 4) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) => oldDelegate.values != values;
}
