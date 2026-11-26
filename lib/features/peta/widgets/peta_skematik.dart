import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/jalur.dart';
import '../map/penanda_peta.dart';
import '../peta_state.dart';

/// Geometri skematik Gunung Bawakaraeng dalam koordinat ternormalisasi (0–1).
/// Hanya untuk pratinjau (web & widget test) — di Android/iOS dipakai peta MapLibre asli.
abstract final class SkemaPeta {
  static const basecamp = Offset(0.2, 0.97);
  static const pos1 = Offset(0.31, 0.78);
  static const pos2 = Offset(0.41, 0.63);
  static const posisi = Offset(0.47, 0.55);
  static const pos3 = Offset(0.58, 0.42);
  static const pos8 = Offset(0.67, 0.28);
  static const puncak = Offset(0.78, 0.13);

  static const jalurA = [basecamp, Offset(0.26, 0.86), pos1, Offset(0.36, 0.7), pos2, posisi, pos3, pos8, puncak];
  static const jalurB = [
    Offset(0.06, 0.98),
    Offset(0.1, 0.8),
    Offset(0.2, 0.64),
    Offset(0.36, 0.53),
    Offset(0.52, 0.47),
    Offset(0.62, 0.37),
    pos8,
  ];
  static const jalurC = [Offset(0.95, 0.9), Offset(0.86, 0.76), Offset(0.74, 0.6), Offset(0.69, 0.45), pos8];

  /// Posisi pendaki saat salah masuk Jalur B (layar 12).
  static const posisiSalah = Offset(0.58, 0.4);

  static const mataAir = [pos2, Offset(0.6, 0.6)];
  static const sinyal = [Offset(0.33, 0.8)];
}

enum ModePeta { navigasi, salahJalur, tanda }

/// Peta skematik (bukan peta asli): ilustrasi jalur A/B/C, pos, posisi, target.
class PetaSkematik extends StatelessWidget {
  const PetaSkematik({super.key, this.lapisan = const LapisanPeta(), this.mode = ModePeta.navigasi, this.label = true});

  final LapisanPeta lapisan;
  final ModePeta mode;
  final bool label;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomPaint(
        painter: _PetaSkematikPainter(lapisan: lapisan, mode: mode, label: label),
        size: Size.infinite,
      ),
    );
  }
}

class _PetaSkematikPainter extends CustomPainter {
  _PetaSkematikPainter({required this.lapisan, required this.mode, required this.label});

  final LapisanPeta lapisan;
  final ModePeta mode;
  final bool label;

  bool get _satelit => lapisan.jenis == JenisPeta.satelit;

  @override
  void paint(Canvas canvas, Size size) {
    // Geser ke kiri agar tidak tertutup tombol kontrol di sisi kanan.
    Offset p(Offset n) => Offset((0.02 + n.dx * 0.78) * size.width, n.dy * size.height);

    // Latar
    final bg = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        _satelit
            ? [const Color(0xFF3E5A3A), const Color(0xFF2B3F2C), const Color(0xFF4F5F45)]
            : [const Color(0xFFF3F5F7), const Color(0xFFEDF0F3), const Color(0xFFF5F6F7)],
        const [0, 0.5, 1],
      );
    canvas.drawRect(Offset.zero & size, bg);

    // Bayangan bukit (hillshade lembut)
    final shade = Paint()
      ..color = (_satelit ? Colors.black : AppColors.navy).withValues(alpha: _satelit ? 0.18 : 0.035)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
    canvas.drawOval(
      Rect.fromCenter(center: p(const Offset(0.75, 0.2)), width: size.width * 0.6, height: size.height * 0.5),
      shade,
    );
    canvas.drawOval(
      Rect.fromCenter(center: p(const Offset(0.2, 0.55)), width: size.width * 0.5, height: size.height * 0.4),
      shade,
    );

    if (lapisan.kontur) _kontur(canvas, size);

    // Sungai
    final sungai = Path()..moveTo(size.width * 0.3, size.height * 0.48);
    sungai.cubicTo(
      size.width * 0.5,
      size.height * 0.42,
      size.width * 0.7,
      size.height * 0.36,
      size.width,
      size.height * 0.24,
    );
    canvas.drawPath(
      sungai,
      Paint()
        ..color = const Color(0xFF8FB8E8).withValues(alpha: _satelit ? 0.6 : 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Zona rawan longsor
    if (lapisan.rawan) {
      final zona = Path()
        ..addOval(
          Rect.fromCenter(center: p(const Offset(0.86, 0.42)), width: size.width * 0.22, height: size.height * 0.16),
        );
      canvas.drawPath(zona, Paint()..color = AppColors.red.withValues(alpha: 0.12));
      _putus(
        canvas,
        zona,
        Paint()
          ..color = AppColors.red.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
        5,
        4,
      );
    }

    // Jalur alternatif B & C
    if (lapisan.jalurAlternatif || mode == ModePeta.salahJalur) {
      final alpha = mode == ModePeta.salahJalur ? 1.0 : 0.85;
      _garis(canvas, SkemaPeta.jalurB.map(p).toList(), AppColors.trailB.withValues(alpha: alpha), 3.5, putus: true);
      _garis(canvas, SkemaPeta.jalurC.map(p).toList(), AppColors.trailC.withValues(alpha: alpha), 3.5, putus: true);
      if (label) {
        _lencana(canvas, p(const Offset(0.13, 0.76)), 'B', AppColors.trailB);
        _lencana(canvas, p(const Offset(0.8, 0.68)), 'C', AppColors.trailC);
      }
    }

    // Jalur A: sudah dilalui (abu putus-putus), segmen aktif (oranye), sisa (navy)
    final a = SkemaPeta.jalurA.map(p).toList();
    final iPosisi = SkemaPeta.jalurA.indexOf(SkemaPeta.posisi);
    final iTarget = SkemaPeta.jalurA.indexOf(SkemaPeta.pos3);
    if (mode == ModePeta.salahJalur) {
      _garis(canvas, a, AppColors.trailA, 4);
    } else {
      _garis(canvas, a.sublist(iTarget), AppColors.trailA, 4);
      _garis(canvas, a.sublist(0, iPosisi + 1), AppColors.telemetryGray, 3.5, putus: true);
      _garis(canvas, a.sublist(iPosisi, iTarget + 1), AppColors.orange, 5);
    }

    if (lapisan.mataAir) {
      for (final m in SkemaPeta.mataAir.where((m) => m != SkemaPeta.pos2)) {
        lukisPenanda(canvas, p(m), gayaPos(JenisPos.sumberAir, 'A'), d: 22);
      }
    }
    if (lapisan.sinyal) {
      for (final s in SkemaPeta.sinyal) {
        _titik(canvas, p(s) + const Offset(-16, 0), AppColors.orangeInk, 4);
      }
    }

    // Pos
    lukisPenanda(canvas, p(SkemaPeta.basecamp) + const Offset(0, -6), gayaPos(JenisPos.basecamp, 'A'));
    lukisPenanda(canvas, p(SkemaPeta.pos1), gayaPos(JenisPos.pos, 'A'));
    lukisPenanda(canvas, p(SkemaPeta.pos2), gayaPos(lapisan.mataAir ? JenisPos.sumberAir : JenisPos.pos, 'A'));
    lukisPenanda(canvas, p(SkemaPeta.pos8), gayaPos(JenisPos.persimpangan, 'A'));
    lukisPenanda(canvas, p(SkemaPeta.puncak), gayaPos(JenisPos.puncak, 'A'));
    if (label) {
      _teks(canvas, 'Pos 1 (Pinus)', p(SkemaPeta.pos1) + const Offset(18, -8));
      _teks(canvas, 'Pos 2 (Mata Air)', p(SkemaPeta.pos2) + const Offset(-110, -8));
      _teks(canvas, 'Pos 8 Simpang', p(SkemaPeta.pos8) + const Offset(18, -8));
      _teks(canvas, 'Puncak 2.830 mdpl', p(SkemaPeta.puncak) + const Offset(-122, -8));
      _teks(canvas, 'Basecamp', p(SkemaPeta.basecamp) + const Offset(18, -14));
    }

    switch (mode) {
      case ModePeta.salahJalur:
        _posisi(canvas, p(SkemaPeta.posisiSalah), merah: true);
        if (label) _chip(canvas, p(SkemaPeta.pos8) + const Offset(-60, 20), 'Pos 8 (Jalur A)');
      case ModePeta.navigasi:
        _target(canvas, p(SkemaPeta.pos3));
        if (label) _chip(canvas, p(SkemaPeta.pos3) + const Offset(22, -2), 'Target: Pos 3');
        _posisi(canvas, p(SkemaPeta.posisi));
      case ModePeta.tanda:
        _posisi(canvas, p(SkemaPeta.posisi));
    }
  }

  void _kontur(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _satelit ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFD5DBE2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 9; i++) {
      final y = 0.08 + i * 0.11;
      final path = Path()..moveTo(-10, size.height * (y + 0.06));
      path.cubicTo(
        size.width * 0.3,
        size.height * (y - 0.02),
        size.width * 0.6,
        size.height * (y + 0.08),
        size.width + 10,
        size.height * (y - 0.04),
      );
      canvas.drawPath(path, paint);
    }
    if (!label) return;
    const garis = [(0.86, '2.100m'), (0.7, '2.300m'), (0.52, '2.500m'), (0.34, '2.700m')];
    for (final (y, t) in garis) {
      _teks(canvas, t, Offset(size.width * (y < 0.6 ? 0.42 : 0.07), size.height * y), kecil: true, abu: true);
    }
  }

  void _garis(Canvas canvas, List<Offset> pts, Color color, double width, {bool putus = false}) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (putus) {
      _putus(canvas, path, paint, 8, 7);
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(path, paint);
    }
  }

  void _putus(Canvas canvas, Path path, Paint paint, double dash, double gap) {
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, math.min(d + dash, m.length)), paint);
      }
    }
  }

  void _target(Canvas c, Offset o) {
    c.drawCircle(o, 20, Paint()..color = AppColors.orange.withValues(alpha: 0.2));
    c.drawCircle(o, 12, Paint()..color = AppColors.orange);
    c.drawCircle(
      o,
      12,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    c.drawRect(Rect.fromCenter(center: o, width: 6, height: 6), Paint()..color = Colors.white);
  }

  void _posisi(Canvas c, Offset o, {bool merah = false}) {
    final warna = merah ? AppColors.red : const Color(0xFF1E88E5);
    c.drawCircle(o, 26, Paint()..color = warna.withValues(alpha: 0.15));
    final arah = Path()
      ..moveTo(o.dx, o.dy - 24)
      ..lineTo(o.dx + 7, o.dy - 12)
      ..lineTo(o.dx - 7, o.dy - 12)
      ..close();
    c.drawPath(arah, Paint()..color = AppColors.orange);
    c.drawCircle(o, 10, Paint()..color = Colors.white);
    c.drawCircle(o, 7, Paint()..color = merah ? AppColors.red : AppColors.navy);
  }

  void _titik(Canvas c, Offset o, Color warna, double r) {
    c.drawCircle(o, r + 2, Paint()..color = Colors.white);
    c.drawCircle(o, r, Paint()..color = warna);
  }

  void _lencana(Canvas c, Offset o, String teks, Color warna) {
    final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 30, height: 20), const Radius.circular(5));
    c.drawRRect(rect, Paint()..color = warna);
    final tp = _tp(teks, AppTypography.labelMd.copyWith(color: Colors.white, fontSize: 12, letterSpacing: 0));
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  void _chip(Canvas c, Offset kiriTengah, String teks) {
    final tp = _tp(teks, AppTypography.labelMd.copyWith(color: Colors.white, letterSpacing: 0));
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(kiriTengah.dx, kiriTengah.dy - tp.height / 2 - 6, tp.width + 20, tp.height + 12),
      const Radius.circular(6),
    );
    c.drawRRect(rect, Paint()..color = AppColors.navy);
    tp.paint(c, Offset(rect.left + 10, rect.top + 6));
  }

  void _teks(Canvas c, String teks, Offset o, {bool kecil = false, bool abu = false}) {
    final warna = _satelit ? Colors.white : (abu ? AppColors.telemetryGray : AppColors.ink);
    final dasar = kecil
        ? AppTypography.bodySm.copyWith(fontSize: 10.5)
        : AppTypography.labelMd.copyWith(fontSize: 11, letterSpacing: 0);
    final tp = _tp(
      teks,
      dasar.copyWith(
        color: warna,
        shadows: _satelit ? const [Shadow(blurRadius: 3)] : const [Shadow(color: Colors.white, blurRadius: 4)],
      ),
    );
    tp.paint(c, o);
  }

  TextPainter _tp(String teks, TextStyle style) => TextPainter(
    text: TextSpan(text: teks, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(covariant _PetaSkematikPainter old) =>
      old.lapisan != lapisan || old.mode != mode || old.label != label;
}
