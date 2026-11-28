import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/buttons.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/rekaman_notifier.dart';
import 'gunung_cards.dart';

/// Layar gunung dibuka setelah paket Standar terkonfirmasi di perangkat.
class AksesGunung extends ConsumerStatefulWidget {
  const AksesGunung({super.key, this.gunungId, required this.child});

  final String? gunungId;
  final Widget child;

  @override
  ConsumerState<AksesGunung> createState() => _AksesGunungState();
}

class _AksesGunungState extends ConsumerState<AksesGunung> {
  String? _terpasang;

  @override
  Widget build(BuildContext context) {
    final id = widget.gunungId ?? ref.watch(gunungDiPetaProvider);
    if (id == null) return widget.child;
    final g = ref.watch(gunungProvider(id));
    if (g == null) return widget.child;
    final mengunduh = g.status == StatusPaket.mengunduh;
    if (!mengunduh) _terpasang = g.siapOffline ? id : null;
    // Pembaruan paket yang sudah ada tidak menutup layar yang sedang dibuka.
    if (_terpasang == id) return widget.child;
    // Rekaman yang sudah berjalan harus tetap bisa dipantau dan dihentikan.
    if (widget.gunungId == null && ref.watch(rekamanProvider).aktif) return widget.child;
    return Scaffold(
      appBar: DetailAppBar(title: g.nama),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.xl),
        children: [
          Text('Unduh peta dulu', style: AppTypography.headlineSm.c(AppColors.ink)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Peta Standar ${g.nama} perlu ada di perangkat sebelum jalurnya bisa dipakai. '
            'Setelah diunduh, peta tetap jalan tanpa sinyal.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (mengunduh) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(value: g.progres, minHeight: 6),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => ref.read(daftarGunungProvider.notifier).batalkan(id),
              child: Text('Batalkan unduhan (${(g.progres * 100).round()}%)'),
            ),
          ] else
            PrimaryButton(
              label: 'Unduh gunung (± ${g.ukuranPaketMb} MB)',
              onPressed: () => unduhPaket(context, ref, id),
            ),
        ],
      ),
    );
  }
}
