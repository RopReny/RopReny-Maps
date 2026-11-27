import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../map/peta_jalur_map.dart';
import '../peta_state.dart';
import '../../navigasi/tujuan_provider.dart';
import '../widgets/jenis_peta_sheet.dart';
import '../widgets/keselamatan_widgets.dart';
import '../widgets/kompas_peta.dart';
import '../widgets/map_controls.dart';
import '../widgets/navigasi_info.dart';

/// Peta layar penuh: hanya peta, kompas, kontrol, dan ringkasan target pos.
class PetaLayarPenuhScreen extends ConsumerStatefulWidget {
  const PetaLayarPenuhScreen({super.key});

  @override
  ConsumerState<PetaLayarPenuhScreen> createState() => _PetaLayarPenuhScreenState();
}

class _PetaLayarPenuhScreenState extends ConsumerState<PetaLayarPenuhScreen> {
  final _kontroler = PetaKontroler();

  @override
  void initState() {
    super.initState();
    // Sembunyikan status bar & navigasi sistem; usap tepi layar untuk memunculkannya sementara.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _keluar() => context.canPop() ? context.pop() : context.go(Routes.peta);

  @override
  Widget build(BuildContext context) {
    final gunungId = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final ikutiArah = ref.watch(ikutiArahProvider);

    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: KeyedSubtree(key: ValueKey(gunungId), child: ref.watch(petaBuilderProvider)(gunungId, _kontroler)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  const Positioned(left: 0, top: 0, child: KompasPeta()),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: MapControls(
                      onLayers: () => showJenisPetaSheet(context),
                      onLokasi: _kontroler.pusatkan,
                      onTujuan: () => showPilihTujuanSheet(context, ref),
                      onLayarPenuh: _keluar,
                      layarPenuh: true,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ModeRotasiChip(ikutiArah: ikutiArah),
                        const SizedBox(height: 8),
                        _PanelRingkas(onSos: () => context.push(Routes.darurat)),
                      ],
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

/// Ringkasan navigasi di bawah peta layar penuh: target pos, jarak, ETA, elevasi, tombol SOS.
class _PanelRingkas extends ConsumerWidget {
  const _PanelRingkas({required this.onSos});

  final VoidCallback onSos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tujuan = ref.watch(navTujuanProvider);
    final namaTujuan = ref.watch(tujuanProvider)?.nama;
    final nav = ref.watch(navigasiProvider);
    final jalur = ref.watch(jalurAktifProvider);
    final elevasi = ref.watch(ketinggianProvider).meter ?? ref.watch(posisiProvider).value?.elevasi;
    final berikut = nav?.posBerikut;

    final judul = namaTujuan != null
        ? 'Ke $namaTujuan'
        : jalur == null
        ? 'Belum memilih jalur'
        : nav == null
        ? 'Menunggu posisi GPS…'
        : berikut == null
        ? 'Tiba di ${jalur.turun ? 'basecamp' : 'puncak'}'
        : 'Menuju ${berikut.pos.nama}';
    final detail = [
      if (tujuan != null) ...[
        Fmt.km(tujuan.jarakM / 1000),
        formatEta(tujuan.eta),
      ] else ...[
        if (nav?.jarakKePosM != null) Fmt.km(nav!.jarakKePosM! / 1000),
        if (nav?.etaKePos != null) formatEta(nav!.etaKePos!),
      ],
      if (elevasi != null) '${Fmt.ribuan(elevasi.round())} mdpl',
    ].join(' · ');

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(judul, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.titleMd),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: AppTypography.labelMd.copyWith(
                      fontSize: 14,
                      color: AppColors.navy,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 64,
          height: 64,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
            ),
            onPressed: onSos,
            child: Text('SOS', style: AppTypography.titleMd.copyWith(color: AppColors.white)),
          ),
        ),
      ],
    );
  }
}
