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
class MainShell extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(peringatanProvider, (sebelum, baru) {
      if (baru != null && baru.id != sebelum?.id) context.go(Routes.petaPeringatan(baru.kueri));
    });

    return Scaffold(
      body: PengawasKeselamatan(child: shell),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            for (final (icon, label) in _items)
              NavigationDestination(icon: Icon(icon), selectedIcon: Icon(icon, fill: 1), label: label),
          ],
        ),
      ),
    );
  }
}
