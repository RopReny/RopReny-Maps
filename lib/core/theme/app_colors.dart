import 'package:flutter/material.dart';

/// Palet warna RopReny Maps, sesuai docs/DESIGN.md dan ringkasan di PRD.
abstract final class AppColors {
  // Permukaan
  static const white = Color(0xFFFFFFFF);
  static const background = Color(0xFFF8F9FB);
  static const card = Color(0xFFF4F6F8);
  static const border = Color(0xFFE3E7EC);
  static const surfaceHigh = Color(0xFFE6E8EA);
  static const surfaceHighest = Color(0xFFE0E3E5);

  // Teks
  static const ink = Color(0xFF191C1E);
  static const inkVariant = Color(0xFF43474E);
  static const heading = Color(0xFF022448);
  static const telemetryGray = Color(0xFF64748B);
  static const outline = Color(0xFF74777F);
  static const outlineVariant = Color(0xFFC4C6CF);

  // Merek & fungsi
  static const navy = Color(0xFF1E3A5F);
  static const navyPressed = Color(0xFF152A45);
  static const navySoft = Color(0xFFD5E3FF);

  /// Oranye logo RopReny Maps (#FE4604) — untuk logo & layar pembuka.
  static const brand = Color(0xFFFE4604);
  static const orange = Color(0xFFF57C00);
  static const orangeSoft = Color(0xFFFFDCC6);
  static const orangeInk = Color(0xFF964900);
  static const red = Color(0xFFD32F2F);
  static const redSoft = Color(0xFFFFDAD6);
  static const green = Color(0xFF2E7D32);
  static const greenSoft = Color(0x1A2E7D32); // rgba(46,125,50,0.1)

  static const greenBright = Color(0xFF66BB6A);

  /// Hijau terang untuk angka positif di atas latar navy.
  static const greenOnDark = Color(0xFFA3F69C);
  static const navyMuted = Color(0xFF4A6491);

  // Kartografi
  static const contour = Color(0xFFDDE2E8);
  static const mapBackground = Color(0xFFE9ECEF);

  /// Penanda peta: air, puncak, area tenda.
  static const water = Color(0xFF1E88E5);
  static const summit = Color(0xFF8D4A12);
  static const earth = Color(0xFF6D4C41);

  // Warna jalur — selalu disertai huruf A/B/C
  static const trailA = Color(0xFF1E3A5F);
  static const trailB = Color(0xFF7B4FB8);
  static const trailC = Color(0xFF00838F);

  /// Jalur buatan pengguna (D, E, F, ...).
  static const trailD = Color(0xFFB5461A);
  static const trailE = Color(0xFF2E7D32);
  static const trailF = Color(0xFFAD1457);

  static Color trail(String kode) => switch (kode) {
    'A' => trailA,
    'B' => trailB,
    'C' => trailC,
    'D' => trailD,
    'E' => trailE,
    'F' => trailF,
    _ => const [trailD, trailE, trailF][kode.codeUnitAt(0) % 3],
  };

  /// Bayangan lembut untuk kontrol mengambang & bottom sheet.
  static const softShadow = [
    BoxShadow(
      color: Color(0x141E3A5F), // rgba(30,58,95,0.08)
      blurRadius: 20,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];
}
