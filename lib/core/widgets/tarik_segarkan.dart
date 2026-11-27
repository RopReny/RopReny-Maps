import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Tarik ke bawah untuk memuat ulang halaman: indikator putar oranye (warna merek) yang tampil
/// minimal sebentar agar animasinya terlihat, getar ringan saat selesai, lalu halaman
/// "memantul" muncul dari tengah ke luar (sedikit mengecil & redup → membesar melewati ukuran asli → pas).
/// Anak harus bisa digulir; pakai `physics: const AlwaysScrollableScrollPhysics()` agar halaman pendek pun bisa ditarik.
class TarikSegarkan extends StatefulWidget {
  const TarikSegarkan({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Lama minimum animasi memuat (pemuatan lokal sering selesai dalam hitungan milidetik).
  static const lamaMinimum = Duration(milliseconds: 700);

  /// Lama animasi halaman muncul kembali setelah selesai memuat.
  static const lamaMuncul = Duration(milliseconds: 520);

  @override
  State<TarikSegarkan> createState() => _TarikSegarkanState();
}

class _TarikSegarkanState extends State<TarikSegarkan> with SingleTickerProviderStateMixin {
  // Nilai 1 = halaman tampil normal; animasi berjalan 0 → 1 setelah memuat selesai.
  late final _muncul = AnimationController(vsync: this, duration: TarikSegarkan.lamaMuncul, value: 1);

  late final _skala = Tween(begin: 0.92, end: 1.0).animate(CurvedAnimation(parent: _muncul, curve: Curves.easeOutBack));
  late final _redup = Tween(begin: 0.35, end: 1.0).animate(
    CurvedAnimation(
      parent: _muncul,
      curve: const Interval(0, 0.6, curve: Curves.easeOut),
    ),
  );

  @override
  void dispose() {
    _muncul.dispose();
    super.dispose();
  }

  Future<void> _segarkan() async {
    HapticFeedback.selectionClick();
    await Future.wait([widget.onRefresh(), Future<void>.delayed(TarikSegarkan.lamaMinimum)]);
    HapticFeedback.lightImpact();
    if (mounted) unawaited(_muncul.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.orange,
      backgroundColor: AppColors.white,
      strokeWidth: 3,
      displacement: 32,
      onRefresh: _segarkan,
      child: FadeTransition(
        opacity: _redup,
        child: ScaleTransition(scale: _skala, child: widget.child),
      ),
    );
  }
}
