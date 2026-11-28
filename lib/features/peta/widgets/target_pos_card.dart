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
          Text('Pilih jalur pendakian dulu', style: AppTypography.headlineSm.c(AppColors.ink)),
          const SizedBox(height: 4),
          Text(
            'Navigasi pos, estimasi tiba, dan peringatan keluar jalur aktif setelah kamu memilih gunung '
            'dan jalur yang akan dilalui.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: 'Pilih Gunung & Jalur', onPressed: () => context.go(Routes.pilihGunung)),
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
          Text('Di luar area jalur', style: AppTypography.headlineSm.c(AppColors.ink)),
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
                      style: AppTypography.headlineMd.copyWith(fontSize: 22, color: AppColors.ink),
                    ),
                    if (berikut?.pos.subjudul != null) Text(berikut!.pos.subjudul!, style: AppTypography.bodyMd),
                  ],
                ),
              ),
              if (nav.etaKePos != null) ...[
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatEta(nav.etaKePos!), style: AppTypography.telemetryMd),
                    Text('Estimasi Tiba', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                  ],
                ),
              ],
            ],
          ),
          if (berikut != null) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: AppTypography.bodyMd.c(AppColors.inkVariant),
                children: [
                  TextSpan(text: '${Fmt.km(nav.jarakKePosM! / 1000)} lagi'),
                  if (nav.naikKePosM != null)
                    TextSpan(text: ' · ${nav.naikKePosM! >= 0 ? '+' : ''}${Fmt.ribuan(nav.naikKePosM!.round())} m'),
                  if (nav.bearingKePos != null)
                    TextSpan(
                      text: ' · ${nav.bearingKePos!.round()}° ${arahMataAngin(nav.bearingKePos!, singkat: true)}',
                    ),
                  TextSpan(
                    text: ' · ${nav.jarakKeJalurM.round()} m dari jalur',
                    style: nav.jarakKeJalurM > 50 ? AppTypography.bodyMd.w(600).c(AppColors.red) : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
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
                Text('${(nav.progresSegmen * 100).round()}%', style: AppTypography.bodySm.w(600).c(AppColors.ink)),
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
              child: LinearProgressIndicator(value: nav.progresSegmen, minHeight: 6),
            ),
          ],
        ],
      );
    }

    return Material(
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
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TrailBadge(kode: jalur.jalur.kode, label: jalur.jalur.nama, compact: true),
                          Text(
                            jalur.turun ? 'Turun' : 'Segmen Aktif',
                            style: AppTypography.bodySm.w(500).c(AppColors.telemetryGray),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('Detail Rute', style: AppTypography.bodyMd.w(600).c(AppColors.navy)),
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
    );
  }
}
