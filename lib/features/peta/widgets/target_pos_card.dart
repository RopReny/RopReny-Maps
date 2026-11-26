import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../kompas/widgets/compass_dial.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import 'keselamatan_widgets.dart';

// Kartu target pos berikutnya (layar 09).
class TargetPosCard extends ConsumerWidget {
  const TargetPosCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nav = ref.watch(navigasiProvider);
    final jalur = ref.watch(jalurAktifProvider);
    final posisi = ref.watch(posisiProvider).value;

    Widget isi;
    if (jalur == null) {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pilih jalur pendakian dulu', style: AppTypography.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Navigasi pos, estimasi tiba, dan peringatan keluar jalur aktif setelah kamu memilih gunung '
            'dan jalur yang akan dilalui.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Pilih Gunung & Jalur',
            leadingIcon: Symbols.landscape,
            onPressed: () => context.go(Routes.pilihGunung),
          ),
        ],
      );
    } else if (posisi == null || nav == null) {
      isi = Row(
        children: [
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(width: 12),
          Expanded(child: Text('Menunggu posisi GPS… Pastikan langit terlihat.', style: AppTypography.bodyMd)),
        ],
      );
    } else if (nav.jarakKeJalurM > 2000) {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Di luar area jalur', style: AppTypography.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Kamu ${Fmt.km(nav.jarakKeJalurM / 1000)} dari ${jalur.jalur.namaLengkap}. '
            'Navigasi pos aktif setelah tiba di basecamp.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: 12),
          const TombolRuteBasecamp(),
        ],
      );
    } else {
      final berikut = nav.posBerikut;
      final sebelum = nav.posSebelum;
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      berikut == null ? 'Tiba di ${jalur.turun ? 'basecamp' : 'puncak'}' : 'Menuju ${berikut.pos.nama}',
                      style: AppTypography.headlineMd.copyWith(fontSize: 22),
                    ),
                    if (berikut?.pos.subjudul != null) Text(berikut!.pos.subjudul!, style: AppTypography.bodyMd),
                  ],
                ),
              ),
              if (nav.etaKePos != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.orangeSoft.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: [
                      Text(formatEta(nav.etaKePos!), style: AppTypography.telemetryMd.c(AppColors.orangeInk)),
                      Text('Estimasi Tiba', style: AppTypography.bodySm),
                    ],
                  ),
                ),
            ],
          ),
          if (berikut != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _Statistik(Symbols.straighten, AppColors.red, '${Fmt.km(nav.jarakKePosM! / 1000)} lagi'),
                  if (nav.naikKePosM != null)
                    _Statistik(
                      nav.naikKePosM! >= 0 ? Symbols.trending_up : Symbols.trending_down,
                      AppColors.green,
                      '${nav.naikKePosM! >= 0 ? '+' : ''}${Fmt.ribuan(nav.naikKePosM!.round())} m',
                    ),
                  if (nav.bearingKePos != null)
                    _Statistik(
                      Symbols.explore,
                      AppColors.orange,
                      '${nav.bearingKePos!.round()}° ${arahMataAngin(nav.bearingKePos!, singkat: true)}',
                    ),
                  _Statistik(
                    Symbols.near_me,
                    nav.jarakKeJalurM > 50 ? AppColors.red : AppColors.navy,
                    '${nav.jarakKeJalurM.round()} m dari jalur',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Flexible(
                  child: Text(
                    sebelum?.pos.nama ?? 'Awal',
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(nav.progresSegmen * 100).round()}%',
                  style: AppTypography.labelMd.copyWith(color: AppColors.ink, letterSpacing: 0),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    berikut.pos.nama,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(value: nav.progresSegmen, minHeight: 10),
            ),
          ],
        ],
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: AppRadius.card, boxShadow: AppColors.softShadow),
      child: Material(
        color: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.card,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (jalur != null) ...[
                  Row(
                    children: [
                      TrailBadge(kode: jalur.jalur.kode, label: jalur.jalur.nama, compact: true),
                      const SizedBox(width: 8),
                      Text(
                        jalur.turun ? 'Turun' : 'Segmen Aktif',
                        style: AppTypography.labelMd.copyWith(color: AppColors.orangeInk, letterSpacing: 0),
                      ),
                      const Spacer(),
                      Text(
                        'Detail Rute',
                        style: AppTypography.labelMd.copyWith(color: AppColors.navy, letterSpacing: 0),
                      ),
                      const Icon(Symbols.chevron_right, size: 18, color: AppColors.navy),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                isi,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Statistik extends StatelessWidget {
  const _Statistik(this.ikon, this.warna, this.teks);

  final IconData ikon;
  final Color warna;
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(ikon, size: 18, color: warna),
      const SizedBox(width: 6),
      Text(teks, style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.ink, letterSpacing: 0)),
    ],
  );
}
