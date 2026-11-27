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
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/bagikan_teks.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/rekaman_notifier.dart';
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
      backgroundColor: AppColors.white,
      appBar: DetailAppBar(
        title: 'Detail Gunung',
        onShare: () => bagikanTeks(teksGunung(gunung, jalur), judul: gunung.nama),
      ),
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Symbols.landscape, size: 16, color: AppColors.inkVariant),
                      const SizedBox(width: 6),
                      Text(
                        '${gunung.provinsi} · RopReny Maps',
                        style: AppTypography.labelMd.copyWith(letterSpacing: 0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('Informasi lengkap rute dan paket peta ${gunung.nama}', style: AppTypography.bodyMd),
                ],
              ),
            ),
            _Hero(gunung: gunung),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
              child: _PaketPetaSection(gunung: gunung),
            ),
            const SizedBox(height: AppSpacing.lg + 4),
            Padding(
              padding: AppSpacing.pagePadding,
              child: jalur.isEmpty
                  ? const SectionHeader(
                      title: 'Pilihan Jalur Pendakian',
                      subtitle: 'Belum ada jalur yang dipetakan',
                      trailing: Icon(Symbols.hiking, color: AppColors.navy),
                    )
                  : _LangkahPilihJalur(jumlah: jalur.length, sudahDipilih: _dipilih != null),
            ),
            const SizedBox(height: AppSpacing.md),
            if (jalur.isEmpty)
              Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SaranJalurOsm(gunung: gunung, onTersimpan: _setelahTersimpan),
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(
                      judul: 'Jalur gunung ini belum dipetakan',
                      isi:
                          'Peta dasar tetap bisa diunduh untuk offline. Untuk navigasi pos & peringatan keluar jalur, '
                          'tambahkan jalurnya sendiri dari berkas GPX/KML (Strava, Wikiloc, AllTrails, dll.) '
                          'atau dari rekaman pendakianmu.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      label: 'Tambah Jalur Sendiri',
                      leadingIcon: Symbols.add_road,
                      onPressed: () => _tambahJalur(gunung),
                    ),
                    const SizedBox(height: 10),
                    OutlineRowButton(
                      label: 'Buka Peta & Rekam Jalur di Lapangan',
                      icon: Symbols.footprint,
                      onPressed: () {
                        ref.read(gunungPetaProvider.notifier).atur(gunungId);
                        context.go(Routes.peta);
                      },
                    ),
                  ],
                ),
              ),
            if (gunung.dariOsm) ...[
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ditambahkan dari pencarian OpenStreetMap · data © kontributor OpenStreetMap',
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: 10),
                    OutlineRowButton(
                      label: 'Hapus dari Daftar',
                      icon: Symbols.delete,
                      iconColor: AppColors.red,
                      onPressed: () async {
                        if (ref.read(gunungPetaProvider) == gunungId) ref.read(gunungPetaProvider.notifier).hapus();
                        await ref.read(daftarGunungProvider.notifier).hapusKustom(gunungId);
                        if (context.mounted) context.go(Routes.pilihGunung);
                      },
                    ),
                  ],
                ),
              ),
            ],
            for (final j in jalur)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
                child: _JalurCard(
                  jalur: j,
                  dipilih: _dipilih == j.id,
                  aktif: rencana?.gunungId == gunungId && rencana?.naikId == j.id,
                  onPilih: () {
                    HapticFeedback.selectionClick();
                    setState(() => _dipilih = j.id);
                  },
                  onDetail: () => context.push(Routes.detailJalur(gunungId, j.id)),
                ),
              ),
            if (jalur.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
                child: OutlineRowButton(
                  label: 'Tambah Jalur Sendiri (GPX / KML / Rekaman)',
                  icon: Symbols.add_road,
                  onPressed: () => _tambahJalur(gunung),
                ),
              ),
            if (jalur.length > 1) ...[
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PERENCANAAN LANJUTAN', style: AppTypography.labelMd.c(AppColors.inkVariant)),
                    const SizedBox(height: 12),
                    OutlineRowButton(
                      label: 'Bandingkan ${jalur.length} Jalur Sekaligus',
                      icon: Symbols.compare_arrows,
                      onPressed: () => context.push(Routes.bandingkanJalur(gunungId)),
                    ),
                    const SizedBox(height: 10),
                    OutlineRowButton(
                      label: 'Rencanakan Lintas Jalur (Naik–Turun)',
                      icon: Symbols.alt_route,
                      iconColor: AppColors.orange,
                      onPressed: () => context.push(Routes.rencanaPendakian(gunungId)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: jalur.isEmpty
          ? null
          : BottomActionBar(
              footnote: pilihan == null
                  ? 'Wajib memilih 1 jalur — navigasi & peringatan dihitung dari jalur ini'
                  : 'Naik & turun lewat ${pilihan.nama}. Beda jalur? Pakai Rencana Lintas Jalur.',
              child: PrimaryButton(
                label: pilihan == null ? 'Pilih jalur di atas dulu' : 'Gunakan ${pilihan.namaLengkap}',
                leadingIcon: pilihan == null ? Symbols.touch_app : Symbols.check_circle,
                color: pilihan == null ? AppColors.navy : AppColors.trail(pilihan.kode),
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
    return SizedBox(
      height: 260,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (gunung.id == 'bawakaraeng')
            Image.asset('assets/images/bawakaraeng_hero.jpg', fit: BoxFit.cover)
          else if (gunung.gambar != null)
            Image.asset(gunung.gambar!, fit: BoxFit.cover)
          else
            const ColoredBox(color: AppColors.navy),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x330A1A2E), Color(0x000A1A2E), Color(0xE60A1A2E)],
                stops: [0, 0.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 14,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                const Spacer(),
                if (cuaca != null && kondisi != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: const BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.pill),
                    child: Row(
                      children: [
                        Icon(kondisi.ikon, size: 16, color: AppColors.white),
                        const SizedBox(width: 6),
                        Text(
                          'Puncak ${cuaca.puncak.suhu.round()}°C · ${kondisi.label}',
                          style: AppTypography.labelMd.copyWith(
                            fontSize: 12,
                            color: AppColors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: AppSpacing.page,
            right: AppSpacing.page,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Symbols.location_on, size: 16, color: AppColors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${gunung.wilayah}, ${gunung.provinsi}'.toUpperCase(),
                        style: AppTypography.labelMd.c(AppColors.white.withValues(alpha: 0.9)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(gunung.nama, style: AppTypography.headlineLg.copyWith(fontSize: 28, color: AppColors.white)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Symbols.altitude, size: 18, color: AppColors.white),
                    const SizedBox(width: 6),
                    Text(
                      Fmt.mdpl(gunung.ketinggian),
                      style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.white, letterSpacing: 0),
                    ),
                    if (gunung.kesulitan != null) ...[
                      Text('   •   ', style: AppTypography.bodySm.c(AppColors.white)),
                      Flexible(
                        child: Text(
                          'Tingkat Kesulitan: ${gunung.kesulitan}',
                          style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.white, letterSpacing: 0),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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

  /// Memperbarui = hapus lalu unduh ulang agar tile terbaru dari OpenStreetMap.
  Future<void> _perbarui() async {
    setState(() => _memperbarui = true);
    await ref.read(daftarGunungProvider.notifier).hapus(widget.gunung.id);
    if (!mounted) return;
    await unduhPaket(context, ref, widget.gunung.id);
    if (mounted) setState(() => _memperbarui = false);
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gunung;
    final siap = g.siapOffline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Paket Peta Offline',
          trailing: StatusChip(
            label: siap ? 'Tersimpan' : 'Belum diunduh',
            tone: siap ? ChipTone.success : ChipTone.neutral,
          ),
        ),
        const SizedBox(height: 12),
        _PaketCard(
          icon: Symbols.layers,
          iconColor: AppColors.navy,
          judul: 'Peta Standar (Topografi)',
          terverifikasi: siap,
          deskripsi: 'Kontur, jalur pendakian, sungai & desa · zoom 9–14 · ± ${g.ukuranPaketMb} MB · area ± 14 × 14 km',
          catatan: siap ? 'Tersimpan di perangkat' : 'Unduh selagi ada internet',
          aksi: siap
              ? SoftButton(
                  label: _memperbarui ? 'Memeriksa...' : 'Perbarui Peta',
                  icon: Symbols.sync,
                  onPressed: _memperbarui ? null : _perbarui,
                )
              : SoftButton(
                  label: g.status == StatusPaket.tersedia
                      ? 'Unduh (± ${g.ukuranPaketMb} MB)'
                      : 'Mengunduh ${(g.progres * 100).round()}%',
                  icon: Symbols.download,
                  onPressed: g.status == StatusPaket.tersedia ? () => unduhPaket(context, ref, g.id) : null,
                ),
        ),
        const SizedBox(height: 12),
        _PaketSatelitCard(gunung: g),
      ],
    );
  }
}

/// Paket satelit & 3D offline (Mapbox): citra satelit + data ketinggian untuk area gunung.
class _PaketSatelitCard extends ConsumerWidget {
  const _PaketSatelitCard({required this.gunung});

  final Gunung gunung;

  Future<void> _unduh(BuildContext context, WidgetRef ref) async {
    final pesan = ScaffoldMessenger.of(context);
    final galat = await ref.read(paketSatelitProvider.notifier).unduh(gunung);
    pesan.showSnackBar(
      SnackBar(content: Text(galat ?? 'Peta satelit & 3D ${gunung.nama} tersimpan. Bisa dipakai tanpa sinyal.')),
    );
  }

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
    if (ya == true) await ref.read(paketSatelitProvider.notifier).hapus(gunung.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(paketSatelitProvider)[gunung.id];
    final siap = p?.siap ?? false;
    final mengunduh = p?.mengunduh ?? false;
    final mb = p?.mb ?? perkiraanSatelitMb;
    return _PaketCard(
      icon: Symbols.satellite_alt,
      iconColor: AppColors.orange,
      judul: 'Peta Satelit & 3D',
      terverifikasi: siap,
      deskripsi:
          'Citra satelit + gunung timbul 3D · zoom $zoomMinSatelit–$zoomMaksSatelit · ± $mb MB · area ± 14 × 14 km',
      catatan: !mapboxTersedia
          ? 'Belum aktif di versi ini'
          : siap
          ? 'Tersimpan · Satelit & 3D bisa tanpa sinyal'
          : 'Unduh pakai Wi-Fi, ukurannya besar',
      aksi: !mapboxTersedia
          ? const SoftButton(label: 'Tidak Tersedia', icon: Symbols.block, onPressed: null)
          : mengunduh
          ? SoftButton(
              label: 'Mengunduh ${((p?.progres ?? 0) * 100).round()}%',
              icon: Symbols.download,
              onPressed: null,
            )
          : siap
          ? SoftButton(label: 'Hapus', icon: Symbols.delete, onPressed: () => _hapus(context, ref, mb))
          : SoftButton(label: 'Unduh (± $mb MB)', icon: Symbols.download, onPressed: () => _unduh(context, ref)),
    );
  }
}

class _PaketCard extends StatelessWidget {
  const _PaketCard({
    required this.icon,
    required this.iconColor,
    required this.judul,
    required this.deskripsi,
    required this.catatan,
    required this.aksi,
    this.terverifikasi = false,
  });

  final IconData icon;
  final Color iconColor;
  final String judul;
  final String deskripsi;
  final String catatan;
  final Widget aksi;
  final bool terverifikasi;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(judul, style: AppTypography.titleMd)),
                        if (terverifikasi) ...[
                          const SizedBox(width: 6),
                          const Icon(Symbols.check_circle, size: 18, color: AppColors.green),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(deskripsi, style: AppTypography.bodyMd),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(catatan, style: AppTypography.bodySm)),
              const SizedBox(width: 10),
              aksi,
            ],
          ),
        ],
      ),
    );
  }
}

/// Kotak penjelasan di atas daftar jalur: memilih jalur adalah langkah wajib.
class _LangkahPilihJalur extends StatelessWidget {
  const _LangkahPilihJalur({required this.jumlah, required this.sudahDipilih});

  final int jumlah;
  final bool sudahDipilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: sudahDipilih ? AppColors.green : AppColors.orange,
                  borderRadius: AppRadius.pill,
                ),
                child: Text(
                  sudahDipilih ? 'JALUR DIPILIH' : 'LANGKAH WAJIB',
                  style: AppTypography.labelSm.copyWith(color: AppColors.white),
                ),
              ),
              const Spacer(),
              const Icon(Symbols.hiking, color: AppColors.white),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Pilih jalur pendakianmu',
            style: AppTypography.headlineSm.copyWith(color: AppColors.white, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            'Ada $jumlah jalur. Urutan pos, estimasi tiba, peringatan keluar jalur, dan jam putar balik '
            'dihitung dari jalur yang kamu pilih. Ketuk kartu untuk memilih.',
            style: AppTypography.bodySm.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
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
    final tagTone = switch (jalur.kode) {
      'A' => ChipTone.warning,
      'B' => ChipTone.neutral,
      _ => ChipTone.danger,
    };
    return Semantics(
      selected: dipilih,
      button: true,
      label: '${jalur.namaLengkap}${dipilih ? ', dipilih' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          boxShadow: dipilih
              ? [BoxShadow(color: warna.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))]
              : AppColors.softShadow,
        ),
        child: Material(
          color: dipilih ? Color.alphaBlend(warna.withValues(alpha: 0.05), AppColors.white) : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.card,
            side: BorderSide(color: dipilih ? warna : AppColors.border, width: dipilih ? 2.5 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPilih,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TrailBadge(kode: jalur.kode, label: jalur.namaLengkap),
                            StatusChip(label: jalur.label, tone: tagTone),
                            if (aktif) const StatusChip(label: 'Sedang dipakai', tone: ChipTone.success, dot: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Indikator pilihan (radio).
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dipilih ? warna : AppColors.white,
                          border: Border.all(color: dipilih ? warna : AppColors.outline, width: 2),
                        ),
                        child: dipilih
                            ? const Icon(Symbols.check, size: 18, color: AppColors.white, weight: 700)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Symbols.cabin, size: 16, color: warna),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Basecamp ${jalur.basecamp.nama} · ${Fmt.mdpl(jalur.basecamp.ketinggian)}',
                          style: AppTypography.labelMd.copyWith(color: AppColors.ink, letterSpacing: 0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(jalur.deskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
                  const SizedBox(height: 12),
                  TwoColumnGrid(
                    children: [
                      MetricTile(
                        icon: Symbols.straighten,
                        iconColor: warna,
                        label: 'Jarak',
                        value: Fmt.km(jalur.jarakKm),
                        color: AppColors.card,
                      ),
                      MetricTile(
                        icon: Symbols.trending_up,
                        iconColor: warna,
                        label: 'Elevasi',
                        value: Fmt.naik(jalur.elevasiNaik),
                        color: AppColors.card,
                      ),
                      MetricTile(
                        icon: Symbols.schedule,
                        iconColor: warna,
                        label: 'Waktu naik',
                        value: '${jalur.waktu} Jam',
                        color: AppColors.card,
                      ),
                      _MataAirTile(teks: jalur.mataAir, warna: warna),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onDetail,
                      icon: const Icon(Symbols.arrow_forward, size: 18),
                      iconAlignment: IconAlignment.end,
                      label: const Text('Lihat pos & profil elevasi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MataAirTile extends StatelessWidget {
  const _MataAirTile({required this.teks, required this.warna});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(Symbols.water_drop, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mata Air', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                Text(teks, style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
