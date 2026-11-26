import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/katalog/katalog.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../widgets/gunung_cards.dart';

/// Layar 04 — Pilih Gunung.
class PilihGunungScreen extends ConsumerStatefulWidget {
  const PilihGunungScreen({super.key});

  @override
  ConsumerState<PilihGunungScreen> createState() => _PilihGunungScreenState();
}

class _PilihGunungScreenState extends ConsumerState<PilihGunungScreen> {
  String _pulau = 'Semua';
  String _cari = '';

  bool _cocok(Gunung g) {
    final q = _cari.trim().toLowerCase();
    return (_pulau == 'Semua' || g.pulau == _pulau) &&
        (q.isEmpty || g.nama.toLowerCase().contains(q) || g.provinsi.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarGunungProvider);
    final terfilter = semua.where(_cocok).toList();
    final diunduh = terfilter.where((g) => g.siapOffline).toList();
    final tersedia = terfilter.where((g) => !g.siapOffline).toList();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppSpacing.page,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Symbols.landscape, color: AppColors.navy, size: 22),
                const SizedBox(width: 6),
                Text('RopReny Maps', style: AppTypography.headlineSm.copyWith(fontSize: 20)),
              ],
            ),
            Text('NAVIGASI PENDAKIAN OFFLINE', style: AppTypography.labelSm.c(AppColors.inkVariant)),
          ],
        ),
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pilih Gunung', style: AppTypography.headlineLg.copyWith(fontSize: 28)),
                const SizedBox(height: 4),
                Text(
                  'Pilih gunung untuk melihat jalur dan unduh peta offline',
                  style: AppTypography.bodyMd.copyWith(fontSize: 15),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  onChanged: (v) => setState(() => _cari = v),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari gunung di Indonesia...',
                    fillColor: AppColors.card,
                    prefixIcon: const Icon(Symbols.search, color: AppColors.inkVariant),
                    suffixIcon: IconButton(
                      tooltip: 'Filter',
                      icon: const Icon(Symbols.tune, color: AppColors.inkVariant),
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: AppSpacing.pagePadding,
              itemCount: Katalog.pulau.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final p = Katalog.pulau[i];
                final aktif = p == _pulau;
                return FilterChip(
                  label: Text(p),
                  selected: aktif,
                  showCheckmark: true,
                  onSelected: (_) => setState(() => _pulau = p),
                  labelStyle: AppTypography.labelMd.copyWith(
                    fontSize: 14,
                    color: aktif ? AppColors.white : AppColors.inkVariant,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Padding(padding: AppSpacing.pagePadding, child: _PenyimpananCard()),
          const SizedBox(height: AppSpacing.lg + 4),

          // ── Sudah diunduh ──
          Padding(
            padding: AppSpacing.pagePadding,
            child: SectionHeader(
              title: 'Sudah Diunduh',
              badge: StatusChip(label: '${diunduh.length} Gunung', tone: ChipTone.success),
              trailing: const Icon(Symbols.offline_pin, color: AppColors.inkVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (diunduh.isEmpty)
            const _Kosong('Belum ada paket peta yang cocok dengan filter.')
          else
            for (final (i, g) in diunduh.indexed)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
                child: i == 0
                    ? GunungUnggulanCard(gunung: g, onTap: () => context.push(Routes.detailGunung(g.id)))
                    : GunungRingkasCard(gunung: g, onTap: () => context.push(Routes.detailGunung(g.id))),
              ),
          const SizedBox(height: AppSpacing.md),

          // ── Tersedia untuk diunduh ──
          Padding(
            padding: AppSpacing.pagePadding,
            child: SectionHeader(
              title: 'Tersedia untuk Diunduh',
              badge: StatusChip(label: '${tersedia.length} Gunung'),
              trailing: const Icon(Symbols.cloud_download, color: AppColors.inkVariant),
            ),
          ),
          const SizedBox(height: 12),
          if (tersedia.isEmpty)
            const _Kosong('Tidak ada gunung lain yang cocok dengan filter.')
          else
            for (final g in tersedia)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
                child: GunungUnduhCard(gunung: g, onTap: () => context.push(Routes.detailGunung(g.id))),
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, 0),
            child: AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Symbols.info, color: AppColors.inkVariant, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Unduh paket peta selagi ada WiFi atau sinyal, sebelum keluar dari jangkauan seluler basecamp.',
                      style: AppTypography.bodyMd.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PenyimpananCard extends ConsumerWidget {
  const _PenyimpananCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpakai = ref.watch(penyimpananTerpakaiProvider);
    final total = ref.watch(totalPenyimpananMbProvider);
    final sisaGb = (total - terpakai) / 1024;
    return AppCard.white(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.navySoft,
                  borderRadius: BorderRadius.circular(AppRadius.base),
                ),
                child: const Icon(Symbols.sd_storage, color: AppColors.navy, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Penyimpanan Peta Offline',
                  style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.ink, letterSpacing: 0),
                ),
              ),
              StatusChip(label: 'Sisa ${Fmt.desimal(sisaGb, 2)} GB'),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: AppRadius.pill,
            child: LinearProgressIndicator(value: terpakai / total, minHeight: 8),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('$terpakai MB terpakai', style: AppTypography.bodySm.w(500)),
              const Spacer(),
              Text('Total ${total ~/ 1024} GB', style: AppTypography.bodySm.w(500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
    child: Text(teks, style: AppTypography.bodyMd),
  );
}
