import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../features/navigasi/navigasi_provider.dart';
import '../../features/navigasi/pengawas_keselamatan.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';

/// Kerangka bottom navigation: Peta, Jalur, Kompas, Cuaca, Saya.
/// Juga membuka layar Peringatan (12) saat mesin navigasi memicu peringatan, dari tab mana pun.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _items = [
    (Symbols.map, 'Peta'),
    (Symbols.conversion_path, 'Jalur'),
    (Symbols.backpack, 'Perlengkapan'),
    (Symbols.partly_cloudy_day, 'Cuaca'),
    (Symbols.account_circle, 'Saya'),
  ];

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> with SingleTickerProviderStateMixin {
  /// Pindah tab: isi tab baru memudar masuk sambil naik sedikit (state tiap tab tetap terjaga).
  late final _masuk = AnimationController(vsync: this, duration: const Duration(milliseconds: 280), value: 1);
  late final _pudar = CurvedAnimation(parent: _masuk, curve: Curves.easeOut);
  late final _naik = Tween(
    begin: const Offset(0, 0.015),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _masuk, curve: Curves.easeOutCubic));
  late int _indeks = widget.shell.currentIndex;

  @override
  void didUpdateWidget(MainShell old) {
    super.didUpdateWidget(old);
    final baru = widget.shell.currentIndex;
    if (baru != _indeks) {
      _indeks = baru;
      // Tab Peta (peta native) langsung tampil: memudarkan tampilan platform bisa berkedip.
      if (baru == 0 || MediaQuery.of(context).disableAnimations) {
        _masuk.value = 1;
      } else {
        _masuk.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _masuk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(peringatanProvider, (sebelum, baru) {
      if (baru != null && baru.id != sebelum?.id) context.go(Routes.petaPeringatan(baru.kueri));
    });
    final shell = widget.shell;

    return Scaffold(
      body: PengawasKeselamatan(
        child: FadeTransition(
          opacity: _pudar,
          child: SlideTransition(position: _naik, child: shell),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          animationDuration: const Duration(milliseconds: 400),
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            for (final (icon, label) in MainShell._items)
              NavigationDestination(icon: Icon(icon), selectedIcon: Icon(icon, fill: 1), label: label),
          ],
        ),
      ),
    );
  }
}
