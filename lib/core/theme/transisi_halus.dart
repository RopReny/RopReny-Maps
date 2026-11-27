import 'package:flutter/material.dart';

/// Transisi halaman yang halus untuk seluruh aplikasi:
/// halaman baru meluncur sedikit dari kanan sambil memudar masuk (kurva melambat di akhir),
/// halaman lama bergeser sedikit ke kiri & meredup — terasa berlapis tanpa gerakan kasar.
class TransisiHalusBuilder extends PageTransitionsBuilder {
  const TransisiHalusBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  static final _masukGeser = Tween(
    begin: const Offset(0.12, 0),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutQuart));
  static final _masukPudar = CurveTween(curve: const Interval(0, 0.7, curve: Curves.easeOut));
  static final _keluarGeser = Tween(
    begin: Offset.zero,
    end: const Offset(-0.06, 0),
  ).chain(CurveTween(curve: Curves.easeOutCubic));
  static final _keluarRedup = Tween(begin: 0.0, end: 0.12).chain(CurveTween(curve: Curves.easeOut));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: secondaryAnimation.drive(_keluarGeser),
      child: _Redup(
        nilai: secondaryAnimation.drive(_keluarRedup),
        child: SlideTransition(
          position: animation.drive(_masukGeser),
          child: FadeTransition(opacity: animation.drive(_masukPudar), child: child),
        ),
      ),
    );
  }
}

/// Lapisan gelap tipis di atas halaman yang sedang ditinggalkan.
class _Redup extends AnimatedWidget {
  const _Redup({required Animation<double> nilai, required this.child}) : super(listenable: nilai);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = (listenable as Animation<double>).value;
    if (v <= 0.001) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: Colors.black.withValues(alpha: v)),
          ),
        ),
      ],
    );
  }
}

/// Tema transisi untuk semua platform.
const temaTransisiHalus = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: TransisiHalusBuilder(),
    TargetPlatform.iOS: TransisiHalusBuilder(),
    TargetPlatform.windows: TransisiHalusBuilder(),
    TargetPlatform.macOS: TransisiHalusBuilder(),
    TargetPlatform.linux: TransisiHalusBuilder(),
    TargetPlatform.fuchsia: TransisiHalusBuilder(),
  },
);
