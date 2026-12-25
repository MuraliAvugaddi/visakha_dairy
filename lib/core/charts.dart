// charts.dart — simple charts drawn by hand (no extra package needed): a donut and a month-by-month bar chart.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

/// A ring split by [values] (for example active / inactive / dropout). The big number in the middle is [centerText].
class DonutChart extends StatelessWidget {
  final List<double> values;
  final List<Color> colors;
  final String centerText, centerLabel;
  final double size;
  const DonutChart({super.key, required this.values, required this.colors, required this.centerText, required this.centerLabel, this.size = 170});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        CustomPaint(size: Size(size, size), painter: _DonutPainter(values, colors)),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(centerText, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Brand.ink, height: 1.1)),
          Text(centerLabel, style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ]),
      ]),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  _DonutPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.17;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Brand.line;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    var total = 0.0;
    for (final v in values) {
      total += v;
    }
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i];
      // a thin gap between pieces
      final gap = values.where((v) => v > 0).length > 1 ? 0.03 : 0.0;
      canvas.drawArc(rect, start + gap / 2, math.max(0.0, sweep - gap), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values || old.colors != colors;
}

/// 12 months, two bars each (new farmers = green, dropouts = red), with grid lines and numbers on the left.
class MonthlyChart extends StatelessWidget {
  final List<int> joined, dropout;
  final double height;
  const MonthlyChart({super.key, required this.joined, required this.dropout, this.height = 190});

  @override
  Widget build(BuildContext context) => SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _MonthlyPainter(joined, dropout)));
}

class _MonthlyPainter extends CustomPainter {
  final List<int> joined, dropout;
  _MonthlyPainter(this.joined, this.dropout);

  static const _m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  void _text(Canvas c, String s, Offset at, {Color color = Brand.muted, double size = 11, bool center = false, bool right = false, FontWeight w = FontWeight.w500}) {
    final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(color: color, fontSize: size, fontWeight: w)), textDirection: TextDirection.ltr)..layout();
    var dx = at.dx;
    if (center) dx -= tp.width / 2;
    if (right) dx -= tp.width;
    tp.paint(c, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    var top = 1;
    for (var i = 0; i < 12; i++) {
      top = math.max(top, math.max(i < joined.length ? joined[i] : 0, i < dropout.length ? dropout[i] : 0));
    }
    // a "nice" top: 4, 8, 12 ... or 5, 10, 20 ...
    final step = top <= 4 ? 1 : (top <= 8 ? 2 : (top <= 20 ? 5 : (top <= 50 ? 10 : (top <= 200 ? 50 : 100))));
    final max = ((top / step).ceil()) * step;
    const left = 30.0, bottom = 22.0, topPad = 8.0;
    final w = size.width - left, h = size.height - bottom - topPad;
    final grid = Paint()
      ..color = Brand.line
      ..strokeWidth = 1;
    for (var v = 0; v <= max; v += step) {
      final y = topPad + h - h * v / max;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      _text(canvas, '$v', Offset(left - 6, y), right: true);
    }
    final slot = w / 12;
    final barW = math.min(10.0, slot * 0.3);
    for (var i = 0; i < 12; i++) {
      final cx = left + slot * i + slot / 2;
      final j = i < joined.length ? joined[i] : 0, d = i < dropout.length ? dropout[i] : 0;
      void bar(double x, int v, Color col) {
        if (v <= 0) return;
        final bh = h * v / max;
        final r = RRect.fromRectAndCorners(Rect.fromLTWH(x, topPad + h - bh, barW, bh), topLeft: const Radius.circular(4), topRight: const Radius.circular(4));
        canvas.drawRRect(r, Paint()..color = col);
        _text(canvas, '$v', Offset(x + barW / 2, topPad + h - bh - 8), center: true, size: 10, color: col, w: FontWeight.w700);
      }

      bar(cx - barW - 1, j, Brand.green);
      bar(cx + 1, d, Brand.red);
      _text(canvas, _m[i], Offset(cx, size.height - 8), center: true, size: slot < 28 ? 9 : 11);
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyPainter old) => old.joined != joined || old.dropout != dropout;
}
