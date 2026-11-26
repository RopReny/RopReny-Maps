import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/format.dart';

/// Satu garis profil elevasi.
class ElevationSeries {
  const ElevationSeries({
    required this.points,
    required this.color,
    this.dashed = false,
    this.fill = false,
    this.markers = const [],
    this.width = 3,
  });

  /// (x, elevasi). x bebas: km atau posisi relatif 0–1.
  final List<(double, double)> points;
  final Color color;
  final bool dashed;
  final bool fill;
  final double width;

  /// Indeks titik yang diberi penanda.
  final List<ElevationMarker> markers;
}

class ElevationMarker {
  const ElevationMarker(this.index, this.color, {this.radius = 4.5});

  final int index;
  final Color color;
  final double radius;
}

/// Grafik profil elevasi sederhana berbasis CustomPainter.
class ElevationChart extends StatelessWidget {
  const ElevationChart({
    super.key,
    required this.series,
    this.height = 160,
    this.yTicks = const [],
    this.minY,
    this.maxY,
    this.highlightX,
    this.highlightLabel,
  });

  final List<ElevationSeries> series;
  final double height;
  final List<double> yTicks;
  final double? minY;
  final double? maxY;

  /// Garis vertikal putus-putus penanda titik penting (mis. titik temu).
  final double? highlightX;
  final String? highlightLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ElevationPainter(
          series: series,
          yTicks: yTicks,
          minY: minY,
          maxY: maxY,
          highlightX: highlightX,
          highlightLabel: highlightLabel,
        ),
      ),
    );
  }
}

class _ElevationPainter extends CustomPainter {
  _ElevationPainter({
    required this.series,
    required this.yTicks,
    this.minY,
    this.maxY,
    this.highlightX,
    this.highlightLabel,
  });

  final List<ElevationSeries> series;
  final List<double> yTicks;
  final double? minY;
  final double? maxY;
  final double? highlightX;
  final String? highlightLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final all = series.expand((s) => s.points).toList();
    if (all.isEmpty) return;
    final xs = all.map((p) => p.$1);
    final ys = all.map((p) => p.$2);
    final x0 = xs.reduce((a, b) => a < b ? a : b);
    final x1 = xs.reduce((a, b) => a > b ? a : b);
    final y0 = minY ?? ys.reduce((a, b) => a < b ? a : b);
    final y1 = maxY ?? ys.reduce((a, b) => a > b ? a : b);

    final left = yTicks.isEmpty ? 6.0 : 44.0;
    const right = 8.0, top = 10.0, bottom = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;

    Offset map((double, double) p) => Offset(
      left + (x1 == x0 ? 0 : (p.$1 - x0) / (x1 - x0)) * w,
      top + h - (y1 == y0 ? 0 : (p.$2 - y0) / (y1 - y0)) * h,
    );

    // Garis bantu horizontal + label sumbu Y
    final grid = Paint()
      ..color = AppColors.contour
      ..strokeWidth = 1;
    for (final t in yTicks) {
      final y = map((x0, t)).dy;
      _dashedLine(canvas, Offset(left, y), Offset(left + w, y), grid, 3, 4);
      final tp = TextPainter(
        text: TextSpan(text: '${Fmt.ribuan(t.round())}m', style: AppTypography.bodySm.copyWith(fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    if (highlightX != null) {
      final hx = map((highlightX!, y0)).dx;
      final p = Paint()
        ..color = AppColors.red.withValues(alpha: 0.7)
        ..strokeWidth = 1;
      _dashedLine(canvas, Offset(hx, top), Offset(hx, top + h), p, 3, 3);
    }

    for (final s in series) {
      if (s.points.length < 2) continue;
      final pts = s.points.map(map).toList();
      final path = _smooth(pts);

      if (s.fill) {
        final area = Path.from(path)
          ..lineTo(pts.last.dx, top + h)
          ..lineTo(pts.first.dx, top + h)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = ui.Gradient.linear(Offset(0, top), Offset(0, top + h), [
              s.color.withValues(alpha: 0.28),
              s.color.withValues(alpha: 0.02),
            ]),
        );
      }

      final stroke = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (s.dashed) {
        for (final metric in path.computeMetrics()) {
          var d = 0.0;
          while (d < metric.length) {
            canvas.drawPath(metric.extractPath(d, d + 6), stroke);
            d += 11;
          }
        }
      } else {
        canvas.drawPath(path, stroke);
      }

      for (final m in s.markers) {
        if (m.index < 0 || m.index >= pts.length) continue;
        canvas.drawCircle(pts[m.index], m.radius + 2, Paint()..color = AppColors.white);
        canvas.drawCircle(pts[m.index], m.radius, Paint()..color = m.color);
      }
    }

    if (highlightX != null && highlightLabel != null) {
      final hx = map((highlightX!, y0)).dx;
      final tp = TextPainter(
        text: TextSpan(
          text: highlightLabel,
          style: AppTypography.labelMd.copyWith(fontSize: 10, color: AppColors.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH((hx - tp.width / 2 - 8).clamp(0, size.width - tp.width - 16), top, tp.width + 16, tp.height + 8),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, Paint()..color = AppColors.white);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.border
          ..style = PaintingStyle.stroke,
      );
      tp.paint(canvas, Offset(rect.left + 8, rect.top + 4));
    }
  }

  /// Kurva halus (Catmull-Rom → Bezier) melalui semua titik.
  Path _smooth(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 0; i < p.length - 1; i++) {
      final p0 = i == 0 ? p[i] : p[i - 1];
      final p1 = p[i];
      final p2 = p[i + 1];
      final p3 = i + 2 < p.length ? p[i + 2] : p2;
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  void _dashedLine(Canvas c, Offset a, Offset b, Paint p, double dash, double gap) {
    final total = (b - a).distance;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      c.drawLine(a + dir * d, a + dir * (d + dash).clamp(0, total), p);
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _ElevationPainter old) =>
      old.series != series || old.highlightX != highlightX || old.yTicks != yTicks;
}
