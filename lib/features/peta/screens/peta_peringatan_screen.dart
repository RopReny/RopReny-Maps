import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../map/peta_jalur_map.dart';
import '../widgets/map_controls.dart';
import '../widgets/peringatan_kartu.dart';
import '../peta_state.dart';

/// Layar 12 — Peta dalam state peringatan (percabangan / salah jalur / keluar jalur).
class PetaPeringatanScreen extends ConsumerStatefulWidget {
  const PetaPeringatanScreen({super.key, required this.jenis});

  final JenisPeringatan jenis;

  @override
  ConsumerState<PetaPeringatanScreen> createState() => _PetaPeringatanScreenState();
}

class _PetaPeringatanScreenState extends ConsumerState<PetaPeringatanScreen> {
  final _kontroler = PetaKontroler();

  void _kembali() {
    ref.read(peringatanProvider.notifier).tutup();
    context.go(Routes.peta);
  }

  void _gantiRencana(DataPeringatan d) {
    final lain = d.jalurLain;
    if (lain == null) return;
    final r = ref.read(rencanaProvider);
    final turun = ref.read(jalurAktifProvider)?.turun ?? false;
    final naikId = r?.naikId ?? d.rencana?.id ?? lain.id;
    ref
        .read(rencanaProvider.notifier)
        .atur(
          RencanaPendakian(
            gunungId: r?.gunungId ?? lain.gunungId,
            naikId: turun ? naikId : lain.id,
            turunId: turun ? lain.id : (r?.turunId ?? lain.id),
          ),
        );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Rencana diganti ke ${lain.namaLengkap} (${lain.kode}).')));
    _kembali();
  }

  DataPeringatan _data() {
    final p = ref.watch(peringatanProvider);
    final nav = ref.watch(navigasiProvider);
    final aktif = ref.watch(jalurAktifProvider);
    final semua = ref.watch(jalurGunungProvider(aktif?.jalur.gunungId ?? gunungAktifDefault));
    final simulasi = widget.jenis == JenisPeringatan.simulasi || (p == null && nav == null);
    if (simulasi) {
      return DataPeringatan(
        jenis: JenisPeringatan.salahJalur,
        deviasiM: 45,
        arahKembali: 160,
        rencana: semua.firstOrNull,
        jalurLain: semua.length > 1 ? semua[1] : null,
        titikCabang: 'Pos 8',
        sisaKm: 4.8,
        posBerikut: 'Pos 7',
        jarakPosKm: 1.2,
        eta: const Duration(hours: 1, minutes: 18),
        simulasi: true,
      );
    }
    final jenis = switch (p?.jenis) {
      JenisPeringatanNav.percabangan => JenisPeringatan.percabangan,
      JenisPeringatanNav.salahJalur => JenisPeringatan.salahJalur,
      JenisPeringatanNav.keluarJalur => JenisPeringatan.keluarJalur,
      null => widget.jenis,
    };
    return DataPeringatan(
      jenis: jenis,
      deviasiM: p?.deviasiM ?? nav?.jarakKeJalurM ?? 0,
      arahKembali: p?.arahKembali ?? (nav == null ? 0 : Geo.bearing(nav.posisi.titik, nav.titikTerdekat)),
      rencana: aktif?.jalur,
      jalurLain: p?.jalurLain ?? semua.where((j) => j.id != aktif?.jalur.id).firstOrNull,
      titikCabang:
          p?.percabangan?.nama ?? nav?.percabanganDepan?.pos.nama ?? nav?.posSebelum?.pos.nama ?? 'percabangan',
      jarakCabangM: p?.jarakPercabanganM ?? nav?.jarakKePercabanganM,
      sisaKm: nav == null ? null : (nav.jalur.panjangM - nav.sepanjangM) / 1000,
      posBerikut: nav?.posBerikut?.pos.nama,
      jarakPosKm: nav?.jarakKePosM == null ? null : nav!.jarakKePosM! / 1000,
      eta: nav?.etaKePos,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data();
    final adaPercabangan = d.jenis != JenisPeringatan.keluarJalur;
    final merah = d.jenis != JenisPeringatan.percabangan;
    final gunungId = ref.watch(rencanaProvider)?.gunungId ?? gunungAktifDefault;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: const TabAppBar(title: 'Peta Navigasi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.md),
        children: [
          if (d.simulasi) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(label: 'SIMULASI — contoh tampilan peringatan', tone: ChipTone.warning),
            ),
            const SizedBox(height: 10),
          ],
          if (merah) ...[KartuPeringatanMerah(data: d), const SizedBox(height: AppSpacing.md)],
          if (adaPercabangan) ...[KartuPercabangan(data: d), const SizedBox(height: AppSpacing.md)],
          SizedBox(
            height: 260,
            child: ClipRRect(
              borderRadius: AppRadius.card,
              child: Stack(
                children: [
                  Positioned.fill(child: ref.watch(petaBuilderProvider)(gunungId, _kontroler)),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: MapButton(icon: Symbols.my_location, label: 'Posisi saya', onTap: _kontroler.pusatkan),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TombolPeringatanBesar(
            warna: merah ? AppColors.red : AppColors.navy,
            ikon: Symbols.navigation,
            teks: d.rencana == null
                ? 'Kembali ke Peta'
                : merah
                ? 'Arahkan Kembali ke Jalur ${d.rencana!.kode} (${d.rencana!.nama})'
                : 'Lanjut di Jalur ${d.rencana!.kode} (${d.rencana!.nama})',
            onTap: _kembali,
          ),
          if (adaPercabangan && d.jalurLain != null) ...[
            const SizedBox(height: 10),
            TombolPeringatanBesar(
              warna: AppColors.surfaceHigh,
              warnaTeks: AppColors.ink,
              ikon: Symbols.swap_calls,
              teks: 'Ganti Rencana ke Jalur ${d.jalurLain!.kode} (${d.jalurLain!.nama})',
              onTap: () => _gantiRencana(d),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          KartuStatusPeringatan(data: d, onSos: () => context.push(Routes.darurat)),
        ],
      ),
    );
  }
}
