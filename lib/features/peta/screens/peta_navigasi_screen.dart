import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/sensors/sensor_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../map/peta_jalur_map.dart';
import '../peta_state.dart';
import '../widgets/ganti_peta_sheet.dart';
import '../widgets/jenis_peta_sheet.dart';
import '../../navigasi/tujuan_provider.dart';
import '../widgets/keselamatan_widgets.dart';
import '../widgets/kompas_peta.dart';
import '../widgets/map_controls.dart';
import '../widgets/tandai_titik_sheet.dart';
import '../widgets/navigasi_info.dart';
import '../widgets/target_pos_card.dart';
import '../widgets/aksi_rekam_bar.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../features/segarkan_data.dart';

/// Layar 09 — Peta Navigasi (layar utama saat di gunung).
class PetaNavigasiScreen extends ConsumerStatefulWidget {
  const PetaNavigasiScreen({super.key});

  @override
  ConsumerState<PetaNavigasiScreen> createState() => _PetaNavigasiScreenState();
}

class _PetaNavigasiScreenState extends ConsumerState<PetaNavigasiScreen> {
  final _kontroler = PetaKontroler();
  Timer? _detak;

  @override
  void initState() {
    super.initState();
    // Detak 1 detik untuk durasi rekaman.
    _detak = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(rekamanProvider).status == StatusRekam.merekam) setState(() {});
    });
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  String get _gunungId => ref.read(gunungDiPetaProvider) ?? gunungAktifDefault;

  void _snack(String teks) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _bukaTandai() async {
    if (ref.read(posisiProvider).value == null) {
      _snack('Menunggu posisi GPS sebelum menandai titik.');
      return;
    }
    final tersimpan = await showTandaiTitikSheet(context);
    if (tersimpan == true && mounted) _snack('Titik tersimpan');
  }

  Future<void> _mulaiRekam() async {
    final izin = ref.read(izinLokasiProvider).value;
    if (izin != StatusIzinLokasi.diizinkan) {
      final s = await ref.read(izinLokasiProvider.notifier).minta();
      if (s != StatusIzinLokasi.diizinkan) {
        _snack('Izin lokasi diperlukan untuk merekam jejak.');
        return;
      }
    }
    final rencana = ref.read(rencanaProvider);
    final gunungTanpaJalur = ref.read(gunungPetaProvider);
    if (gunungTanpaJalur != null) {
      // Rekam bebas di gunung tanpa jalur: hasilnya bisa dijadikan jalur sendiri.
      await ref.read(rekamanProvider.notifier).mulai(gunungId: gunungTanpaJalur);
      HapticFeedback.mediumImpact();
      return;
    }
    if (rencana == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pilih gunung & jalur dulu sebelum merekam.'),
          action: SnackBarAction(label: 'Pilih', onPressed: () => context.go(Routes.pilihGunung)),
        ),
      );
      return;
    }
    final jalur = ref.read(jalurAktifProvider);
    await ref
        .read(rekamanProvider.notifier)
        .mulai(
          gunungId: rencana.gunungId,
          jalurNaikId: rencana.naikId,
          jalurTurunId: rencana.turunId,
          puncak: jalur?.jalur.pos.lastOrNull?.lokasi,
        );
    HapticFeedback.mediumImpact();
  }

  Future<void> _selesaiRekam() async {
    HapticFeedback.heavyImpact();
    final id = await ref.read(rekamanProvider.notifier).selesai();
    if (id != null && mounted) context.push(Routes.ringkasan('$id'));
  }

  @override
  Widget build(BuildContext context) {
    final ikutiArah = ref.watch(ikutiArahProvider);
    // Bangun ulang peta saat gunung yang ditampilkan berganti.
    ref.watch(gunungDiPetaProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: TabAppBar(
        title: 'Peta Navigasi',
        onTitleTap: () => showGantiPetaSheet(context),
        titleTapLabel: 'Ganti gunung atau jalur peta',
      ),
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: _gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          children: [
            if (kDebugMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
                child: SimulasiChip(onTap: () => context.go(Routes.petaPeringatan('simulasi'))),
              ),
            const BannerIzinLokasi(),
            const BannerJalurPerkiraan(),
            const BannerGunungTanpaJalur(),
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 12),
              child: InfoNavigasiBar(),
            ),
            SizedBox(
              height: 380,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: KeyedSubtree(
                      key: ValueKey(_gunungId),
                      child: ref.watch(petaBuilderProvider)(_gunungId, _kontroler),
                    ),
                  ),
                  Positioned(left: 12, top: 12, child: const KompasPeta()),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: MapControls(
                      onLayers: () => showJenisPetaSheet(context),
                      onLokasi: _kontroler.pusatkan,
                      onTujuan: () => showPilihTujuanSheet(context, ref),
                      onLayarPenuh: () => context.push(Routes.petaLayarPenuh),
                    ),
                  ),
                  Positioned(left: 12, bottom: 12, child: ModeRotasiChip(ikutiArah: ikutiArah)),
                  // Melayang di atas peta agar tidak menggeser tata letak.
                  const Positioned(left: 12, right: 12, bottom: 52, child: BannerPetaOffline()),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
              child: TelemetriStrip(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
              child: StripWaktuTerang(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
              child: ref.watch(tujuanProvider) != null
                  ? const TujuanCard()
                  : TargetPosCard(onTap: () => context.go(Routes.jalur)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
              child: AksiRekamBar(
                onTandai: _bukaTandai,
                onMulai: _mulaiRekam,
                onSelesai: _selesaiRekam,
                onSos: () => context.push(Routes.darurat),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
