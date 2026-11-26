import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../router/routes.dart';
import '../theme/app_typography.dart';

/// AppBar layar detail (05–08): kembali, judul, bagikan, avatar.
class DetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DetailAppBar({super.key, required this.title, this.onShare});

  final String title;
  final VoidCallback? onShare;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      leading: IconButton(
        tooltip: 'Kembali',
        icon: const Icon(Symbols.arrow_back_ios_new, size: 22),
        onPressed: () => context.canPop() ? context.pop() : context.go(Routes.pilihGunung),
      ),
      title: Text(title, style: AppTypography.headlineSm),
      actions: [
        if (onShare != null)
          IconButton(tooltip: 'Bagikan', icon: const Icon(Symbols.share, size: 22), onPressed: onShare),
        const SizedBox(width: 8),
      ],
      bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
    );
  }
}

/// Judul seksi dengan pil hitungan opsional dan ikon/aksi di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle, this.badge, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(title, style: AppTypography.headlineSm),
                  ?badge,
                ],
              ),
              if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: AppTypography.bodyMd)],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Logo garis RopReny Maps (aset gambar), dipakai di header.
class LogoRopReny extends StatelessWidget {
  const LogoRopReny({super.key, this.tinggi = 20});

  final double tinggi;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/logo_mark.png',
    height: tinggi,
    semanticLabel: 'Logo RopReny Maps',
    filterQuality: FilterQuality.medium,
  );
}
