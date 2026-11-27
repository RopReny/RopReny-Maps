import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../gunung/widgets/daftar_gunung_widgets.dart' show warnaKetinggian;
import '../../jalur/rencana_state.dart';
import '../../navigasi/rekaman_notifier.dart';

/// Lembar "Ganti Peta": dibuka dengan mengetuk logo / judul di tab Peta.
/// Ganti jalur di gunung yang sama, atau pindah ke gunung lain (lalu pilih jalurnya).
Future<void> showGantiPetaSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => FractionallySizedBox(heightFactor: 0.85, child: _GantiPeta(konteksInduk: context)),
);

class _GantiPeta extends ConsumerWidget {
  const _GantiPeta({required this.konteksInduk});

  /// Konteks layar Peta (bukan lembar) untuk navigasi & snackbar setelah lembar ditutup.
  final BuildContext konteksInduk;

  void _pakaiJalur(BuildContext context, WidgetRef ref, Gunung g, Jalur j) {
    HapticFeedback.mediumImpact();
    ref.read(rencanaProvider.notifier).atur(RencanaPendakian(gunungId: g.id, naikId: j.id, turunId: j.id));
    Navigator.pop(context);
    ScaffoldMessenger.of(konteksInduk).showSnackBar(SnackBar(content: Text('Peta beralih ke ${j.namaLengkap}.')));
  }

  void _bukaGunung(BuildContext context, Gunung g) {
    Navigator.pop(context);
    konteksInduk.push(Routes.detailGunung(g.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merekam = ref.watch(rekamanProvider).aktif;
    final rencana = ref.watch(rencanaProvider);
    final gunungPeta = ref.watch(gunungPetaProvider);
    final idSekarang = ref.watch(gunungDiPetaProvider);
    final sekarang = idSekarang == null ? null : ref.watch(gunungProvider(idSekarang));
    final jalurSekarang = gunungPeta == null && rencana != null ? ref.watch(jalurProvider(rencana.naikId)) : null;
    final jalurLain = sekarang == null
        ? const <Jalur>[]
        : ref.watch(jalurGunungProvider(sekarang.id)).where((j) => j.id != jalurSekarang?.id).toList();

    // Gunung lain yang siap dipakai: punya jalur atau petanya sudah diunduh.
    final gunungLain =
        ref.watch(daftarGunungProvider).where((g) => g.id != idSekarang && (g.adaDataJalur || g.siapOffline)).toList()
          ..sort((a, b) {
            final s =
                (b.adaDataJalur ? 2 : 0) + (b.siapOffline ? 1 : 0) - (a.adaDataJalur ? 2 : 0) - (a.siapOffline ? 1 : 0);
            return s != 0 ? s : a.nama.compareTo(b.nama);
          });

    Widget judul(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, AppSpacing.md, 4, 8),
      child: Text(t.toUpperCase(), style: AppTypography.labelSm),
    );

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 0),
            child: Text('Ganti Peta', style: AppTypography.headlineSm),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
              children: [
                // Yang sedang dipakai.
                judul('Sedang dipakai'),
                Material(
                  color: AppColors.navy,
                  borderRadius: AppRadius.card,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Symbols.map, color: AppColors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sekarang?.nama ?? 'Belum memilih gunung',
                                style: AppTypography.titleMd.c(AppColors.white),
                              ),
                              Text(
                                gunungPeta != null
                                    ? 'Mode rekam jalur baru (tanpa jalur)'
                                    : jalurSekarang == null
                                    ? 'Belum memilih jalur'
                                    : '${jalurSekarang.namaLengkap} (${jalurSekarang.kode})',
                                style: AppTypography.bodySm.c(AppColors.white.withValues(alpha: 0.85)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (merekam) ...[
                  const SizedBox(height: 12),
                  Material(
                    color: AppColors.orangeSoft.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Symbols.radio_button_checked, color: AppColors.red, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sedang merekam jejak. Selesaikan rekaman dulu sebelum mengganti peta, '
                              'agar jejak & peringatan tidak tercampur.',
                              style: AppTypography.bodySm.c(AppColors.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (sekarang != null && jalurLain.isNotEmpty) ...[
                  judul('Jalur lain di ${sekarang.nama}'),
                  for (final j in jalurLain)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: ListTile(
                          enabled: !merekam,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                          leading: TrailBadge(kode: j.kode),
                          title: Text(j.namaLengkap, style: AppTypography.titleMd),
                          subtitle: Text(
                            '${Fmt.km(j.jarakKm)} · ${Fmt.naik(j.elevasiNaik)} · ${j.waktu} jam',
                            style: AppTypography.bodySm,
                          ),
                          trailing: Text(
                            'Pakai',
                            style: AppTypography.labelMd.copyWith(
                              color: merekam ? AppColors.inkVariant : AppColors.orange,
                              fontSize: 14,
                              letterSpacing: 0,
                            ),
                          ),
                          onTap: () => _pakaiJalur(context, ref, sekarang, j),
                        ),
                      ),
                    ),
                ],
                if (gunungLain.isNotEmpty) ...[
                  judul('Gunung lain'),
                  for (final g in gunungLain.take(8))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: ListTile(
                          enabled: !merekam,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
                          leading: CircleAvatar(
                            backgroundColor: warnaKetinggian(g.ketinggian),
                            child: const Icon(Symbols.landscape, color: AppColors.white, size: 20, fill: 1),
                          ),
                          title: Text(g.nama, style: AppTypography.titleMd),
                          subtitle: Text(
                            [
                              g.adaDataJalur ? '${g.jumlahJalur} jalur' : 'Peta dasar',
                              if (g.siapOffline) 'offline',
                            ].join(' · '),
                            style: AppTypography.bodySm,
                          ),
                          trailing: const Icon(Symbols.chevron_right),
                          onTap: () => _bukaGunung(context, g),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, AppSpacing.md),
            child: PrimaryButton(
              label: 'Lihat Semua Gunung',
              leadingIcon: Symbols.travel_explore,
              onPressed: merekam
                  ? null
                  : () {
                      Navigator.pop(context);
                      konteksInduk.go(Routes.pilihGunung);
                    },
            ),
          ),
        ],
      ),
    );
  }
}
