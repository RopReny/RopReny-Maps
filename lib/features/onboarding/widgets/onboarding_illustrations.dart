import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Ilustrasi layar 01: siluet gunung dengan jejak oranye menuju puncak.
class SummitIllustration extends StatelessWidget {
  const SummitIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 650 / 520,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF3F9), Color(0xFFF2F4F6)],
          ),
        ),
        child: CustomPaint(painter: _SummitPainter()),
      ),
    );
  }
}

class _SummitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    Offset p(double x, double y) => Offset(x * s.width, y * s.height);

    // Bayangan gunung belakang (biru muda)
    final back = Path()
      ..moveTo(p(0.03, 0.9).dx, p(0.03, 0.9).dy)
      ..lineTo(p(0.18, 0.75).dx, p(0.18, 0.75).dy)
      ..lineTo(p(0.36, 0.65).dx, p(0.36, 0.65).dy)
      ..lineTo(p(0.46, 0.73).dx, p(0.46, 0.73).dy)
      ..lineTo(p(0.63, 0.57).dx, p(0.63, 0.57).dy)
      ..lineTo(p(0.84, 0.81).dx, p(0.84, 0.81).dy)
      ..lineTo(p(0.98, 0.9).dx, p(0.98, 0.9).dy);
    canvas.drawPath(
      Path.from(back)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      Paint()..color = const Color(0xFFE6EAF0),
    );
    canvas.drawPath(
      back,
      Paint()
        ..color = const Color(0xFFADC8F5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Garis kontur putus-putus
    final contour = Paint()
      ..color = const Color(0xFFADC8F5).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    _dashed(canvas, [p(0.03, 0.75), p(0.5, 0.42), p(0.97, 0.75)], contour);
    _dashed(canvas, [p(0.03, 0.82), p(0.5, 0.5), p(0.97, 0.82)], contour..color = AppColors.outlineVariant);

    // Gunung utama (navy)
    final main = Path()
      ..moveTo(p(0.07, 0.92).dx, p(0.07, 0.92).dy)
      ..lineTo(p(0.24, 0.63).dx, p(0.24, 0.63).dy)
      ..lineTo(p(0.38, 0.52).dx, p(0.38, 0.52).dy)
      ..lineTo(p(0.5, 0.25).dx, p(0.5, 0.25).dy)
      ..lineTo(p(0.61, 0.5).dx, p(0.61, 0.5).dy)
      ..lineTo(p(0.75, 0.6).dx, p(0.75, 0.6).dy)
      ..lineTo(p(0.92, 0.92).dx, p(0.92, 0.92).dy);
    canvas.drawPath(
      Path.from(main)..close(),
      Paint()
        ..shader = ui.Gradient.linear(p(0.5, 0.25), p(0.5, 0.92), [
          AppColors.navy.withValues(alpha: 0.06),
          AppColors.navy.withValues(alpha: 0.0),
        ]),
    );
    canvas.drawPath(
      main,
      Paint()
        ..color = AppColors.navyMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    // Jejak yang sudah dilalui (abu putus-putus)
    final walked = Path()
      ..moveTo(p(0.2, 0.98).dx, p(0.2, 0.98).dy)
      ..quadraticBezierTo(p(0.34, 0.86).dx, p(0.34, 0.86).dy, p(0.38, 0.77).dx, p(0.38, 0.77).dy)
      ..quadraticBezierTo(p(0.4, 0.71).dx, p(0.4, 0.71).dy, p(0.45, 0.69).dx, p(0.45, 0.69).dy);
    final grey = Paint()
      ..color = AppColors.telemetryGray.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    for (final m in walked.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, d + 6), grey);
      }
    }

    // Jejak aktif oranye menuju puncak
    final active = Path()
      ..moveTo(p(0.45, 0.69).dx, p(0.45, 0.69).dy)
      ..cubicTo(p(0.5, 0.6).dx, p(0.5, 0.6).dy, p(0.5, 0.55).dx, p(0.5, 0.55).dy, p(0.52, 0.5).dx, p(0.52, 0.5).dy)
      ..cubicTo(
        p(0.56, 0.44).dx,
        p(0.56, 0.44).dy,
        p(0.54, 0.35).dx,
        p(0.54, 0.35).dy,
        p(0.5, 0.25).dx,
        p(0.5, 0.25).dy,
      );
    canvas.drawPath(
      active,
      Paint()
        ..color = const Color(0xFFD66A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // Penanda posisi & puncak
    canvas.drawCircle(p(0.45, 0.69), 14, Paint()..color = AppColors.orange.withValues(alpha: 0.18));
    canvas.drawCircle(p(0.45, 0.69), 6, Paint()..color = AppColors.white);
    canvas.drawCircle(
      p(0.45, 0.69),
      6,
      Paint()
        ..color = AppColors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawCircle(p(0.5, 0.25), 20, Paint()..color = AppColors.orange.withValues(alpha: 0.18));
    canvas.drawCircle(p(0.5, 0.25), 8, Paint()..color = AppColors.white);
    canvas.drawCircle(
      p(0.5, 0.25),
      8,
      Paint()
        ..color = AppColors.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  void _dashed(Canvas c, List<Offset> pts, Paint paint) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustrasi layar 02: gunung garis dengan tombol unduh & label paket.
class DownloadIllustration extends StatelessWidget {
  const DownloadIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 580 / 460,
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFFF2F4F6), borderRadius: BorderRadius.circular(AppRadius.xl)),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth, h = c.maxHeight;
            return Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _DownloadPainter())),
                Positioned(
                  left: w * 0.64,
                  top: h * 0.1,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                    child: const Icon(Symbols.arrow_downward, color: AppColors.white, size: 32, weight: 600),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DownloadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    Offset p(double x, double y) => Offset(x * s.width, y * s.height);

    final line = Paint()
      ..color = const Color(0xFFDDE0E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(
      Path()
        ..moveTo(0, s.height * 0.5)
        ..cubicTo(p(0.3, 0.3).dx, p(0.3, 0.3).dy, p(0.6, 0.15).dx, p(0.6, 0.15).dy, s.width, p(0, 0.2).dy),
      line,
    );
    final dashed = Paint()
      ..color = const Color(0xFFDDE0E4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final path in [
      Path()
        ..moveTo(0, s.height * 0.68)
        ..cubicTo(p(0.4, 0.5).dx, p(0.4, 0.5).dy, p(0.7, 0.36).dx, p(0.7, 0.36).dy, s.width, s.height * 0.42),
      Path()
        ..moveTo(0, s.height * 0.86)
        ..cubicTo(p(0.4, 0.66).dx, p(0.4, 0.66).dy, p(0.7, 0.6).dx, p(0.7, 0.6).dy, s.width, s.height * 0.6),
    ]) {
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 12) {
          canvas.drawPath(m.extractPath(d, d + 6), dashed);
        }
      }
    }

    final navy = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    // Gunung belakang
    final back = Path()
      ..moveTo(p(0.62, 0.72).dx, p(0.62, 0.72).dy)
      ..lineTo(p(0.75, 0.46).dx, p(0.75, 0.46).dy)
      ..lineTo(p(0.86, 0.72).dx, p(0.86, 0.72).dy);
    canvas.drawPath(Path.from(back)..close(), Paint()..color = const Color(0xFFE6E8EC));
    canvas.drawPath(back, navy);
    // Gunung depan
    final front = Path()
      ..moveTo(p(0.33, 0.72).dx, p(0.33, 0.72).dy)
      ..lineTo(p(0.5, 0.29).dx, p(0.5, 0.29).dy)
      ..lineTo(p(0.69, 0.72).dx, p(0.69, 0.72).dy)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFFE0E3E8));
    canvas.drawPath(front, navy);
    // Lereng salju
    canvas.drawPath(
      Path()
        ..moveTo(p(0.44, 0.6).dx, p(0.44, 0.6).dy)
        ..lineTo(p(0.5, 0.55).dx, p(0.5, 0.55).dy)
        ..lineTo(p(0.56, 0.6).dx, p(0.56, 0.6).dy),
      navy,
    );
    // Garis titik dari puncak
    final dot = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 2;
    for (var y = 0.31; y < 0.55; y += 0.025) {
      canvas.drawLine(p(0.5, y), p(0.5, y + 0.01), dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustrasi layar 03: lingkaran GNSS dengan label akurasi & hemat daya.
class GnssIllustration extends StatelessWidget {
  const GnssIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: LayoutBuilder(
        builder: (context, c) {
          const d = 300.0;
          final left = (c.maxWidth - d) / 2;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: left,
                top: 0,
                width: d,
                height: d,
                child: CustomPaint(painter: _GnssPainter()),
              ),
              Positioned(
                left: left + d / 2 - 66,
                top: d / 2 - 66,
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  child: const Icon(Symbols.my_location, color: AppColors.white, size: 48),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GnssPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFEAF0FA));
    canvas.drawCircle(c, r * 0.86, Paint()..color = const Color(0xFFF4ECEA));
    // Lingkaran putus-putus
    final dash = Paint()
      ..color = AppColors.outline.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.86));
    for (final m in circle.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 4), dash);
      }
    }
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..color = const Color(0xFF8E9BAE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Garis jalur
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.7, c.dy - r * 0.2)
        ..quadraticBezierTo(c.dx - r * 0.2, c.dy - r * 0.35, c.dx + r * 0.3, c.dy - r * 0.25)
        ..quadraticBezierTo(c.dx + r * 0.6, c.dy - r * 0.2, c.dx + r * 0.75, c.dy - r * 0.32),
      Paint()
        ..color = const Color(0xFFF5B67A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.65, c.dy + r * 0.38)
        ..quadraticBezierTo(c.dx - r * 0.3, c.dy + r * 0.15, c.dx, c.dy + r * 0.2)
        ..quadraticBezierTo(c.dx + r * 0.4, c.dy + r * 0.25, c.dx + r * 0.6, c.dy - r * 0.05),
      Paint()
        ..color = const Color(0xFF8E9BAE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
