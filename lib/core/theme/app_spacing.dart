import 'package:flutter/widgets.dart';

/// Skala spasi 8pt dan radius sudut dari DESIGN.md.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 40.0;

  /// Margin luar halaman di ponsel.
  static const page = 16.0;

  /// Target sentuh minimum (aman dipakai dengan sarung tangan).
  static const touch = 56.0;

  static const pagePadding = EdgeInsets.symmetric(horizontal: page);
}

abstract final class AppRadius {
  static const sm = 4.0;
  static const base = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const full = 999.0;

  static const card = BorderRadius.all(Radius.circular(lg));
  static const button = BorderRadius.all(Radius.circular(lg));
  static const pill = BorderRadius.all(Radius.circular(full));
  static const sheet = BorderRadius.vertical(top: Radius.circular(lg));
}
