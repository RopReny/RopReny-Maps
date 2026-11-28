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
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/bagikan_teks.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../peta/map/peta_offline_service.dart';
import '../../peta/map/mesin_peta.dart';
import '../../peta/map/satelit_offline.dart';
import '../../jalur/tambah_jalur.dart';
import '../../jalur/widgets/saran_jalur_osm.dart';
import '../widgets/gunung_cards.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../features/segarkan_data.dart';

/// Layar 05 — Detail Gunung.
class DetailGunungScreen extends ConsumerStatefulWidget {
  const DetailGunungScreen({super.key, required this.gunungId});

  final String gunungId;

  @override
  ConsumerState<DetailGunungScreen> createState() => _DetailGunungScreenState();
}

class _DetailGunungScreenState extends ConsumerState<DetailGunungScreen> {
  String get gunungId => widget.gunungId;

  /// Jalur yang sedang dipilih di layar ini (belum tentu sudah dipakai).
  late String? _dipilih = () {
    final r = ref.read(rencanaProvider);
    return r?.gunungId == gunungId ? r!.naikId : null;
  }();

  @override
  void initState() {
    super.initState();
    // Membuka gunung = memilihnya: Peta, Jalur, Cuaca & Darurat ikut gunung ini walau jalurnya belum dipilih.
    // Tidak saat merekam, agar jejak & peringatan tidak tercampur antar gunung.
    Future.microtask(() {
      if (!mounted || ref.read(rekamanProvider).aktif || ref.read(gunungProvider(gunungId)) == null) return;
      if (ref.read(rencanaProvider)?.gunungId == gunungId) {
        ref.read(gunungPetaProvider.notifier).hapus();
      } else {
        ref.read(gunungPetaProvider.notifier).atur(gunungId);
      }
    });
  }

  void _gunakan(Jalur j, Gunung gunung) {
    HapticFeedback.mediumImpact();
    ref.read(rencanaProvider.notifier).atur(RencanaPendakian(gunungId: gunungId, naikId: j.id, turunId: j.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          gunung.siapOffline
              ? '${j.namaLengkap} dipakai untuk navigasi.'
              : '${j.namaLengkap} dipakai. Paket peta belum diunduh — peta hanya tampil selama ada sinyal.',
        ),
      ),
    );
    context.go(Routes.peta);
  }

  Future<void> _tambahJalur(Gunung gunung) async {
    final id = await tambahJalurSendiri(context, ref, gunung);
    if (id != null) _setelahTersimpan(id);
  }

  void _setelahTersimpan(String id) {
    if (!mounted) return;
    setState(() => _dipilih = id);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Jalur tersimpan & terpilih. Ketuk "Gunakan" untuk memakainya.')));
  }

  @override
  Widget build(BuildContext context) {
    final gunung = ref.watch(gunungProvider(gunungId));
    if (gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Detail Gunung'),
        body: Center(child: Text('Gunung tidak ditemukan.')),
      );
    }
    final jalur = ref.watch(jalurGunungProvider(gunungId));
    final rencana = ref.watch(rencanaProvider);
    final pilihan = jalur.where((j) => j.id == _dipilih).firstOrNull;

    return Scaffold(
      appBar: DetailAppBar(
        title: '',
        onShare: () => bagikanTeks(teksGunung(gunung, jalur), judul: gunung.nama),
      ),
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            _Hero(gunung: gunung),
            Padding(
              padding: AppSpacing.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LabelSeksi('Peta offline'),
                  _PaketPetaSection(gunung: gunung),
                  if (jalur.isEmpty) ...[
                    const JudulSeksi('Jalur pendakian', keterangan: 'Belum ada jalur yang dipetakan'),
                    SaranJalurOsm(gunung: gunung, onTersimpan: _setelahTersimpan),
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(
                      judul: 'Jalur gunung ini belum dipetakan',
                      isi:
                          'Peta dasar tetap bisa diunduh. Untuk navigasi pos & peringatan keluar jalur, tambahkan '
                          'jalurnya dari berkas GPX/KML (Strava, Wikiloc, AllTrails) atau dari rekaman pendakianmu.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(label: 'Tambah Jalur Sendiri', onPressed: () => _tambahJalur(gunung)),
                    const SizedBox(height: AppSpacing.sm),
                    SoftButton(
                      label: 'Buka Peta & Rekam Jalur di Lapangan',
                      expand: true,
                      onPressed: () {
                        ref.read(gunungPetaProvider.notifier).atur(gunungId);
                        context.go(Routes.peta);
                      },
                    ),
                  ] else ...[
                    JudulSeksi(
                      'Pilih jalur',
                      keterangan:
                          'Wajib. Urutan pos, estimasi tiba, peringatan keluar jalur, dan jam putar balik '
                          'dihitung dari jalur yang kamu pilih.',
                    ),
                    for (final j in jalur) ...[
                      _JalurCard(
                        jalur: j,
                        dipilih: _dipilih == j.id,
                        aktif: rencana?.gunungId == gunungId && rencana?.naikId == j.id,
                        onPilih: () {
                          HapticFeedback.selectionClick();
                          setState(() => _dipilih = j.id);
                        },
                        onDetail: () => context.push(Routes.detailJalur(gunungId, j.id)),
                      ),
                      const SizedBox(height: AppSpacing.sm + 4),
                    ],
                    const LabelSeksi('Lainnya', atas: AppSpacing.md),
                    GrupDaftar(
                      children: [
                        BarisDaftar(
                          judul: 'Tambah Jalur Sendiri',
                          isi: 'Dari berkas GPX / KML atau rekaman',
                          panah: true,
                          onTap: () => _tambahJalur(gunung),
                        ),
                        if (jalur.length > 1) ...[
                          BarisDaftar(
                            judul: 'Bandingkan ${jalur.length} jalur',
                            isi: 'Jarak, elevasi, dan waktu berdampingan',
                            panah: true,
                            onTap: () => context.push(Routes.bandingkanJalur(gunungId)),
                          ),
                          BarisDaftar(
                            judul: 'Rencana lintas jalur',
                            isi: 'Naik dan turun lewat jalur berbeda',
                            panah: true,
                            onTap: () => context.push(Routes.rencanaPendakian(gunungId)),
                          ),
                        ],
                      ],
                    ),
                  ],
                  if (gunung.dariOsm) ...[
                    const LabelSeksi('Sumber data'),
                    GrupDaftar(
                      children: [
                        BarisDaftar(
                          judul: 'Hapus dari daftar',
                          warnaJudul: AppColors.red,
                          onTap: () async {
                            final galat = await ref.read(daftarGunungProvider.notifier).hapusKustom(gunungId);
                            if (!context.mounted) return;
                            if (galat != null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(galat)));
                              return;
                            }
                            if (ref.read(gunungPetaProvider) == gunungId) ref.read(gunungPetaProvider.notifier).hapus();
                            if (ref.read(rencanaProvider)?.gunungId == gunungId) {
                              ref.read(rencanaProvider.notifier).hapus();
                            }
                            if (context.mounted) context.go(Routes.pilihGunung);
                          },
                        ),
                      ],
                    ),
                    const CatatanGrup('Ditambahkan dari pencarian OpenStreetMap · data © kontributor OpenStreetMap.'),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: jalur.isEmpty
          ? null
          : BottomActionBar(
              footnote: pilihan == null
                  ? 'Pilih satu jalur untuk mulai navigasi'
                  : 'Naik & turun lewat ${pilihan.nama}. Beda jalur? Pakai rencana lintas jalur.',
              child: PrimaryButton(
                label: pilihan == null ? 'Pilih jalur di atas dulu' : 'Gunakan ${pilihan.namaLengkap}',
                onPressed: pilihan == null ? null : () => _gunakan(pilihan, gunung),
              ),
            ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.gunung});

  final Gunung gunung;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuaca = gunung.adaDataJalur ? ref.watch(cuacaProvider(gunung.id)).value : null;
    final kondisi = cuaca == null ? null : kondisiWmo(cuaca.puncak.kode);
    final gambar = gunung.id == 'bawakaraeng' ? 'assets/images/bawakaraeng_hero.jpg' : gunung.gambar;
    final info = [
      if (gunung.kesulitan != null) 'Kesulitan ${gunung.kesulitan!.toLowerCase()}',
      if (cuaca != null && kondisi != null) 'Puncak ${cuaca.puncak.suhu.round()}°C, ${kondisi.label.toLowerCase()}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (gambar != null) SizedBox(height: 200, width: double.infinity, child: Image.asset(gambar, fit: BoxFit.cover)),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(gunung.nama, style: AppTypography.headlineMd.c(AppColors.ink)),
              const SizedBox(height: 4),
              Text(
                '${Fmt.mdpl(gunung.ketinggian)} · ${gunung.wilayah == '-' ? '' : '${gunung.wilayah}, '}${gunung.provinsi}',
                style: AppTypography.bodyMd,
              ),
              if (info.isNotEmpty) Text(info.join(' · '), style: AppTypography.bodyMd),
            ],
          ),
        ),
      ],
    );
  }
}

class _PaketPetaSection extends ConsumerStatefulWidget {
  const _PaketPetaSection({required this.gunung});

  final Gunung gunung;

  @override
  ConsumerState<_PaketPetaSection> createState() => _PaketPetaSectionState();
}

class _PaketPetaSectionState extends ConsumerState<_PaketPetaSection> {
  bool _memperbarui = false;

  /// Mapbox memperbarui region yang sama sehingga paket lama tetap tersedia saat memulai unduhan.
  Future<void> _perbarui() async {
    setState(() => _memperbarui = true);
    await unduhPaket(context, ref, widget.gunung.id);
    if (mounted) setState(() => _memperbarui = false);
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gunung;
    final siap = g.siapOffline;
    final diLuar = <String>[];
    for (final j in ref.watch(jalurGunungProvider(g.id))) {
      final jalur = ref.watch(jalurLengkapProvider(j.id)) ?? j;
      if (jalur.geometri.any(
        (p) => (p.lat - g.pusat.lat).abs() > radiusPaketDerajat || (p.lon - g.pusat.lon).abs() > radiusPaketDerajat,
      )) {
        diLuar.add(jalur.nama);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GrupDaftar(
          children: [
            _BarisPaket(
              judul: 'Peta Standar (Topografi)',
              isi: 'Kontur, jalur, sungai & desa · ± ${g.ukuranPaketMb} MB',
              status: siap
                  ? 'Tersimpan di perangkat'
                  : g.status == StatusPaket.mengunduh
                  ? 'Mengunduh ${(g.progres * 100).round()}%'
                  : 'Belum diunduh',
              siap: siap,
              aksi: siap
                  ? _TombolKecil(label: _memperbarui ? 'Memeriksa…' : 'Perbarui', onTap: _memperbarui ? null : _perbarui)
                  : g.status == StatusPaket.mengunduh
                  ? _TombolKecil(label: 'Batalkan', onTap: () => ref.read(daftarGunungProvider.notifier).batalkan(g.id))
                  : _TombolKecil(label: 'Unduh', utama: true, onTap: () => unduhPaket(context, ref, g.id)),
            ),
            _PaketSatelit(gunung: g),
          ],
        ),
        CatatanGrup(
          'Area paket ± 14 × 14 km di sekitar puncak.'
          '${diLuar.isEmpty ? '' : ' Sebagian jalur ${diLuar.join(', ')} berada di luar cakupan paket offline.'}',
        ),
      ],
    );
  }
}

/// Paket satelit & 3D offline (Mapbox): citra satelit + data ketinggian untuk area gunung.
class _PaketSatelit extends ConsumerWidget {
  const _PaketSatelit({required this.gunung});

  final Gunung gunung;

  Future<void> _hapus(BuildContext context, WidgetRef ref, int mb) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus peta satelit?'),
        content: Text('Paket satelit & 3D ${gunung.nama} (± $mb MB) dihapus dari perangkat. Peta standar tetap ada.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red, minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true || !context.mounted) return;
    final galat = await ref.read(paketSatelitProvider.notifier).hapus(gunung.id);
    if (galat != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(galat)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(paketSatelitProvider)[gunung.id];
    final siap = p?.siap ?? false;
    final mengunduh = p?.mengunduh ?? false;
    final mb = p?.mb ?? perkiraanSatelitMb;
    return _BarisPaket(
      judul: 'Peta Satelit & 3D',
      isi: 'Citra satelit + gunung timbul · ± $mb MB',
      siap: siap,
      status: !mapboxTersedia
          ? 'Belum aktif di versi ini'
          : siap
          ? 'Tersimpan di perangkat'
          : mengunduh
          ? 'Mengunduh ${((p?.progres ?? 0) * 100).round()}%'
          : 'Sebaiknya unduh pakai Wi-Fi',
      aksi: !mapboxTersedia
          ? null
          : mengunduh
          ? _TombolKecil(label: 'Batalkan', onTap: () => ref.read(paketSatelitProvider.notifier).batalkan(gunung.id))
          : siap
          ? _TombolKecil(label: 'Hapus', bahaya: true, onTap: () => _hapus(context, ref, mb))
          : _TombolKecil(label: 'Unduh', onTap: () => unduhSatelit(context, ref, gunung)),
    );
  }
}

class _BarisPaket extends StatelessWidget {
  const _BarisPaket({
    required this.judul,
    required this.isi,
    required this.status,
    required this.siap,
    required this.aksi,
  });

  final String judul;
  final String isi;
  final String status;
  final bool siap;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.md, 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: AppTypography.bodyLg.w(500).c(AppColors.ink)),
              const SizedBox(height: 2),
              Text(isi, style: AppTypography.bodyMd),
              const SizedBox(height: 2),
              Text(status, style: AppTypography.bodySm.w(500).c(siap ? AppColors.green : AppColors.telemetryGray)),
            ],
          ),
        ),
        if (aksi != null) ...[const SizedBox(width: AppSpacing.sm), aksi!],
      ],
    ),
  );
}

/// Tombol ringkas di kanan baris paket.
class _TombolKecil extends StatelessWidget {
  const _TombolKecil({required this.label, required this.onTap, this.utama = false, this.bahaya = false});

  final String label;
  final VoidCallback? onTap;
  final bool utama;
  final bool bahaya;

  @override
  Widget build(BuildContext context) {
    const ukuran = Size(88, 44);
    if (utama) {
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: ukuran, textStyle: AppTypography.bodyMd.w(600)),
        onPressed: onTap,
        child: Text(label),
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: ukuran,
        foregroundColor: bahaya ? AppColors.red : AppColors.navy,
        textStyle: AppTypography.bodyMd.w(600),
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}

/// Kartu jalur yang bisa dipilih (seperti tombol radio).
class _JalurCard extends StatelessWidget {
  const _JalurCard({
    required this.jalur,
    required this.dipilih,
    required this.aktif,
    required this.onPilih,
    required this.onDetail,
  });

  final Jalur jalur;
  final bool dipilih;

  /// Jalur ini yang sedang dipakai untuk navigasi.
  final bool aktif;
  final VoidCallback onPilih;
  final VoidCallback onDetail;

  @override
  Widget build(BuildContext context) {
    final warna = AppColors.trail(jalur.kode);
    return Semantics(
      selected: dipilih,
      button: true,
      label: '${jalur.namaLengkap}${dipilih ? ', dipilih' : ''}',
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: dipilih ? warna : AppColors.border, width: dipilih ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPilih,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TrailDot(kode: jalur.kode, size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(jalur.namaLengkap, style: AppTypography.bodyLg.w(600).c(AppColors.ink)),
                        ),
                        _Radio(dipilih: dipilih, warna: warna),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        'Basecamp ${jalur.basecamp.nama} · ${Fmt.mdpl(jalur.basecamp.ketinggian)}',
                        jalur.label,
                        if (aktif) 'sedang dipakai',
                      ].join(' · '),
                      style: AppTypography.bodySm.c(AppColors.telemetryGray),
                    ),
                    const SizedBox(height: 8),
                    Text(jalur.deskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
                  ],
                ),
              ),
              DeretAngka(
                item: [
                  ('Jarak', Fmt.km(jalur.jarakKm), null),
                  ('Naik', Fmt.naik(jalur.elevasiNaik), null),
                  ('Waktu naik', jalur.waktu, 'jam'),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 0),
                child: Text('Mata air: ${jalur.mataAir}', style: AppTypography.bodyMd),
              ),
              const Divider(height: 24, indent: AppSpacing.md, endIndent: AppSpacing.md),
              InkWell(
                onTap: onDetail,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 4, AppSpacing.sm, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Lihat pos & profil elevasi', style: AppTypography.bodyMd.w(600).c(AppColors.navy)),
                      ),
                      const Icon(Symbols.chevron_right, color: AppColors.navy, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.dipilih, required this.warna});

  final bool dipilih;
  final Color warna;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: dipilih ? warna : AppColors.white,
      border: Border.all(color: dipilih ? warna : AppColors.outlineVariant, width: 2),
    ),
    child: dipilih ? const Icon(Symbols.check, size: 16, color: AppColors.white, weight: 700) : null,
  );
}
