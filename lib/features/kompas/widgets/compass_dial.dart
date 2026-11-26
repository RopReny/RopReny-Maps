import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Nama arah mata angin 8 penjuru (bahasa Indonesia).
String arahMataAngin(num derajat, {bool singkat = false}) {
  const nama = ['Utara', 'Timur Laut', 'Timur', 'Tenggara', 'Selatan', 'Barat Daya', 'Barat', 'Barat Laut'];
  const kode = ['U', 'TL', 'T', 'TG', 'S', 'BD', 'B', 'BL'];
  final i = ((derajat % 360) / 45).round() % 8;
  return singkat ? kode[i] : nama[i];
}

/// Piringan kompas besar (layar 13). Piringan berputar sehingga arah hadap selalu di atas.
class CompassDial extends StatelessWidget {
  const CompassDial({super.key, required this.heading, this.target, this.targetLabel});

  /// Arah hadap perangkat (derajat dari utara).
  final double heading;

  /// Azimut ke tujuan (derajat dari utara).
  final double? target;
  final String? targetLabel;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _DialPainter(heading: heading, target: target, targetLabel: targetLabel),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.heading, this.target, this.targetLabel});

  final double heading;
  final double? target;
  final String? targetLabel;

  static double _rad(double d) => d * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // Bingkai
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppColors.navy.withValues(alpha: 0.06)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawCircle(c, r * 0.98, Paint()..color = AppColors.surfaceHigh.withValues(alpha: 0.7));
    canvas.drawCircle(c, r * 0.9, Paint()..color = AppColors.white);

    // Lingkaran titik-titik
    final titik = Paint()..color = AppColors.outlineVariant;
    for (var d = 0; d < 360; d += 5) {
      final a = _rad(d.toDouble());
      canvas.drawCircle(c + Offset(math.sin(a), -math.cos(a)) * r * 0.94, 0.9, titik);
    }

    // Piringan berputar: sudut layar = derajat - heading
    Offset at(double derajat, double rr) {
      final a = _rad(derajat - heading);
      return c + Offset(math.sin(a), -math.cos(a)) * rr;
    }

    final garis = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.6;
    for (var d = 0; d < 360; d += 45) {
      canvas.drawLine(at(d.toDouble(), r * 0.86), at(d.toDouble(), r * 0.76), garis);
    }

    const label = {0: 'U', 45: 'TL', 90: 'T', 135: 'TG', 180: 'S', 225: 'BD', 270: 'B', 315: 'BL'};
    label.forEach((d, t) {
      final utama = d % 90 == 0;
      final style = utama
          ? AppTypography.headlineSm.copyWith(fontSize: 22, color: d == 0 ? AppColors.red : AppColors.heading)
          : AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.ink);
      _teksPutar(canvas, t, at(d.toDouble(), r * 0.66), _rad(d - heading), style);
      if (utama) {
        _teksPutar(
          canvas,
          '$d°',
          at(d.toDouble(), r * 0.53),
          _rad(d - heading),
          AppTypography.bodySm.copyWith(fontSize: 10, color: d == 0 ? AppColors.red : AppColors.inkVariant),
        );
      }
    });

    // Penanda tujuan
    if (target != null) {
      final a = _rad(target! - heading);
      final p1 = c + Offset(math.sin(a), -math.cos(a)) * r * 0.9;
      final p2 = c + Offset(math.sin(a), -math.cos(a)) * r * 0.78;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = AppColors.orange
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );
      if (targetLabel != null) {
        _teksPutar(
          canvas,
          targetLabel!,
          c + Offset(math.sin(a), -math.cos(a)) * r * 1.0,
          a,
          AppTypography.labelSm.copyWith(color: AppColors.orange, fontSize: 11),
        );
      }
    }

    // Jarum: menunjuk utara magnetik
    final aU = _rad(-heading);
    final arah = Offset(math.sin(aU), -math.cos(aU));
    final samping = Offset(-arah.dy, arah.dx);
    final ujungU = c + arah * r * 0.62;
    final ujungS = c - arah * r * 0.62;
    canvas.drawPath(
      Path()
        ..moveTo(ujungU.dx, ujungU.dy)
        ..lineTo((c + samping * 14).dx, (c + samping * 14).dy)
        ..lineTo((c - samping * 14).dx, (c - samping * 14).dy)
        ..close(),
      Paint()..color = AppColors.red,
    );
    canvas.drawPath(
      Path()
        ..moveTo(ujungS.dx, ujungS.dy)
        ..lineTo((c + samping * 14).dx, (c + samping * 14).dy)
        ..lineTo((c - samping * 14).dx, (c - samping * 14).dy)
        ..close(),
      Paint()..color = AppColors.navy,
    );
    canvas.drawCircle(c, 20, Paint()..color = AppColors.white);
    canvas.drawCircle(c, 12, Paint()..color = AppColors.navy);

    // Penunjuk arah hadap (segitiga oranye di atas)
    final atas = Offset(c.dx, c.dy - r * 0.98);
    canvas.drawPath(
      Path()
        ..moveTo(atas.dx - 10, atas.dy - 4)
        ..lineTo(atas.dx + 10, atas.dy - 4)
        ..lineTo(atas.dx, atas.dy + 12)
        ..close(),
      Paint()..color = AppColors.orange,
    );
  }

  void _teksPutar(Canvas canvas, String teks, Offset pusat, double sudut, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: teks, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(pusat.dx, pusat.dy);
    canvas.rotate(sudut);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) => old.heading != heading || old.target != target;
}

/// Kompas mini di layar peta. Ketuk: ganti mode rotasi. Tekan lama: buka layar Kompas.
class MiniCompass extends StatelessWidget {
  const MiniCompass({
    super.key,
    required this.heading,
    required this.target,
    required this.onTap,
    required this.onLongPress,
    this.ikutiArah = false,
  });

  final double heading;
  final double target;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool ikutiArah;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Kompas mini, arah ${heading.round()} derajat. Ketuk untuk ganti mode, tekan lama untuk kompas.',
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            boxShadow: AppColors.softShadow,
          ),
          child: CustomPaint(
            painter: _MiniPainter(heading: heading, target: target, ikutiArah: ikutiArah),
          ),
        ),
      ),
    );
  }
}

class _MiniPainter extends CustomPainter {
  _MiniPainter({required this.heading, required this.target, required this.ikutiArah});

  final double heading;
  final double target;
  final bool ikutiArah;

  static double _rad(double d) => d * math.pi / 180;
  static Offset _arah(double rad) => Offset(math.sin(rad), -math.cos(rad));

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero) - const Offset(0, 6);
    const r = 25.0;

    // Mawar mata angin: "utara peta" berada di atas (mode utara) atau berputar ikut arah hadap.
    final putar = ikutiArah ? _rad(-heading) : 0.0;
    final tepi = Paint()
      ..color = AppColors.outlineVariant
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var d = 0; d < 360; d += 30) {
      final a = _arah(putar + _rad(d.toDouble()));
      final utama = d % 90 == 0;
      canvas.drawLine(c + a * (r - (utama ? 5 : 3)), c + a * r, tepi..strokeWidth = utama ? 1.8 : 1.1);
    }

    // Huruf mata angin utama.
    const huruf = {0: 'U', 90: 'T', 180: 'S', 270: 'B'};
    for (final MapEntry(key: d, value: h) in huruf.entries) {
      final tp = TextPainter(
        text: TextSpan(
          text: h,
          style: AppTypography.labelMd.copyWith(
            fontSize: d == 0 ? 10 : 8,
            fontWeight: FontWeight.w800,
            color: d == 0 ? AppColors.red : AppColors.telemetryGray,
            letterSpacing: 0,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + _arah(putar + _rad(d.toDouble())) * (r - 11);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    // Jarum utara (merah) – selatan (abu): selalu menunjuk utara sebenarnya.
    final u = _arah(putar);
    final sisi = Offset(-u.dy, u.dx) * 3.6;
    final jarumU = Path()
      ..moveTo((c + u * 13).dx, (c + u * 13).dy)
      ..lineTo((c + sisi).dx, (c + sisi).dy)
      ..lineTo((c - sisi).dx, (c - sisi).dy)
      ..close();
    final jarumS = Path()
      ..moveTo((c - u * 13).dx, (c - u * 13).dy)
      ..lineTo((c + sisi).dx, (c + sisi).dy)
      ..lineTo((c - sisi).dx, (c - sisi).dy)
      ..close();
    if (!ikutiArah) {
      // Mode utara-di-atas: jarum tetap, panah navy menunjukkan arah hadap ponsel.
      canvas.drawPath(jarumU, Paint()..color = AppColors.red.withValues(alpha: 0.35));
      canvas.drawPath(jarumS, Paint()..color = AppColors.outlineVariant.withValues(alpha: 0.6));
      final h = _arah(_rad(heading));
      final hs = Offset(-h.dy, h.dx);
      final panah = Path()
        ..moveTo((c + h * 15).dx, (c + h * 15).dy)
        ..lineTo((c - h * 8 + hs * 8).dx, (c - h * 8 + hs * 8).dy)
        ..lineTo((c - h * 3).dx, (c - h * 3).dy)
        ..lineTo((c - h * 8 - hs * 8).dx, (c - h * 8 - hs * 8).dy)
        ..close();
      canvas.drawShadow(panah, Colors.black, 1.5, false);
      canvas.drawPath(panah, Paint()..color = AppColors.navy);
    } else {
      canvas.drawPath(jarumU, Paint()..color = AppColors.red);
      canvas.drawPath(jarumS, Paint()..color = AppColors.telemetryGray);
      canvas.drawCircle(c, 2.2, Paint()..color = AppColors.white);
    }

    // Arah ke pos tujuan: titik oranye di tepi.
    final t = _arah(_rad(target) + putar);
    canvas.drawCircle(c + t * (r + 1), 5, Paint()..color = AppColors.white);
    canvas.drawCircle(c + t * (r + 1), 3.6, Paint()..color = AppColors.orange);

    final tp = TextPainter(
      text: TextSpan(
        text: '${heading.round()}° ${arahMataAngin(heading, singkat: true)}',
        style: AppTypography.labelMd.copyWith(fontSize: 10.5, color: AppColors.ink, letterSpacing: 0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(size.width / 2 - tp.width / 2, size.height - tp.height - 3));
  }

  @override
  bool shouldRepaint(covariant _MiniPainter old) =>
      old.heading != heading || old.ikutiArah != ikutiArah || old.target != target;
}
