import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../features/navigasi/sensor_providers.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../../features/peta/widgets/keselamatan_widgets.dart';
import '../theme/app_typography.dart';
import 'app_bars.dart';

/// Header layar tab (09, 12, 13, 14, 15, 18): logo oranye, judul, dan status GPS — seragam di semua tab.
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({super.key, required this.title, this.status, this.onTitleTap, this.titleTapLabel});

  final String title;

  /// Bila diisi, logo + judul bisa diketuk (ditandai panah ▾), mis. untuk mengganti gunung/jalur di Peta.
  final VoidCallback? onTitleTap;
  final String? titleTapLabel;

  /// Widget status di kanan; default pil satelit.
  final Widget? status;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  Widget _judul() {
    final isi = Row(
      mainAxisSize: onTitleTap == null ? MainAxisSize.max : MainAxisSize.min,
      children: [
        const LogoRopReny(tinggi: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headlineSm.copyWith(fontSize: 20, color: AppColors.ink),
          ),
        ),
        if (onTitleTap != null) const Icon(Symbols.expand_more, color: AppColors.inkVariant, size: 22),
      ],
    );
    if (onTitleTap == null) return isi;
    return Semantics(
      button: true,
      label: titleTapLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTitleTap,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2), child: isi),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: AppSpacing.page,
      title: _judul(),
      actions: [
        status ??
            const Row(mainAxisSize: MainAxisSize.min, children: [SatelitPill(), SizedBox(width: 6), BateraiPill()]),
        const SizedBox(width: AppSpacing.page),
      ],
      bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
    );
  }
}

/// Pil status GPS: akurasi posisi saat ini (mis. "±4 m"), atau "GPS…" saat mencari.
class SatelitPill extends ConsumerWidget {
  const SatelitPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(posisiProvider).value;
    final warna = p == null
        ? AppColors.telemetryGray
        : p.akurasi <= 10
        ? AppColors.green
        : p.akurasi <= 30
        ? AppColors.orangeInk
        : AppColors.red;
    return Semantics(
      label: p == null ? 'Mencari sinyal GPS' : 'Akurasi GPS ${p.akurasi.round()} meter',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Symbols.satellite_alt, size: 16, color: warna),
            const SizedBox(width: 6),
            Text(
              p == null ? 'GPS…' : '±${p.akurasi.round()} m',
              style: AppTypography.labelMd.copyWith(color: warna, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// AppBar sederhana dengan panah kembali (10, 11, 16, 17, 19).
class BackTitleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BackTitleAppBar({super.key, required this.title, this.onBack, this.actions = const [], this.ios = false});

  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;

  /// Pakai ikon chevron (gaya 17 & 19) alih-alih panah.
  final bool ios;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: Icon(ios ? Symbols.arrow_back_ios_new : Symbols.arrow_back, size: 22),
        onPressed: onBack ?? () => context.canPop() ? context.pop() : context.go(Routes.peta),
      ),
      title: Text(title, overflow: TextOverflow.ellipsis, style: AppTypography.headlineSm.copyWith(fontSize: 19)),
      actions: [...actions, const SizedBox(width: 8)],
      bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
    );
  }
}
