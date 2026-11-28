import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/koordinat.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../../navigasi/sensor_providers.dart';
import '../../peta/map/migrasi_peta_lama.dart';
import '../../peta/map/satelit_offline.dart';
import '../pengaturan_state.dart';

/// Layar 19 — Pengaturan: navigasi, perekaman GPS, sensor, peta offline, darurat.
///
/// Gaya daftar berkelompok: label seksi kecil, grup putih bergaris tipis, catatan kaki di bawah grup.
/// Setiap perubahan langsung disimpan & berlaku, jadi tidak ada tombol Simpan.
class PengaturanScreen extends ConsumerStatefulWidget {
  const PengaturanScreen({super.key});

  @override
  ConsumerState<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends ConsumerState<PengaturanScreen> {
  late Pengaturan _p = ref.read(pengaturanProvider);

  void _kembali() => context.canPop() ? context.pop() : context.go(Routes.saya);

  void _ubah(Pengaturan baru) {
    setState(() => _p = baru);
    unawaited(ref.read(pengaturanProvider.notifier).simpan(baru));
  }

  Future<void> _hapusPaket(Gunung g) async {
    final ya = await _konfirmasiHapus(
      'Hapus peta ${g.nama}?',
      'Paket ${g.ukuranPaketMb} MB akan dihapus dari perangkat. Kamu perlu internet untuk mengunduhnya lagi.',
    );
    if (ya && mounted) await _hasilHapus(ref.read(daftarGunungProvider.notifier).hapus(g.id));
  }

  Future<void> _hapusSatelit(String id, String nama, int mb) async {
    final ya = await _konfirmasiHapus(
      'Hapus satelit & 3D $nama?',
      'Paket $mb MB akan dihapus dari perangkat. Kamu perlu internet untuk mengunduhnya lagi.',
    );
    if (ya && mounted) await _hasilHapus(ref.read(paketSatelitProvider.notifier).hapus(id));
  }

  Future<bool> _konfirmasiHapus(String judul, String isi) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red, minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return ya == true;
  }

  Future<void> _hasilHapus(Future<String?> proses) async {
    final galat = await proses;
    if (mounted && galat != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(galat)));
  }

  Future<void> _bersihkanCache() async {
    final pesan = ScaffoldMessenger.of(context);
    try {
      await ref.read(petaOfflineServiceProvider).bersihkanCache();
      pesan.showSnackBar(const SnackBar(content: Text('Cache peta sementara dibersihkan.')));
    } catch (_) {
      pesan.showSnackBar(const SnackBar(content: Text('Gagal membersihkan cache peta.')));
    }
  }

  static String _singkat(String nama) => nama.replaceFirst('Gunung', 'Gn.');

  @override
  Widget build(BuildContext context) {
    final semuaGunung = ref.watch(daftarGunungProvider);
    final paket = semuaGunung.where((g) => g.siapOffline).toList();
    final satelit = [
      for (final MapEntry(:key, :value) in ref.watch(paketSatelitProvider).entries)
        if (value.siap) (semuaGunung.where((g) => g.id == key).firstOrNull, key, value),
    ];
    final terpakai = paket.fold(0, (s, g) => s + g.ukuranPaketMb) + satelit.fold(0, (s, x) => s + x.$3.mb);
    final petaLama = hasilHapusPetaLama(ref.read(sharedPreferencesProvider));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: BackTitleAppBar(title: 'Pengaturan', ios: true, onBack: _kembali),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          // ── Navigasi ─────────────────────────────────────────────
          const LabelSeksi('Peringatan'),
          GrupDaftar(
            children: [
              _BarisSaklar(
                judul: 'Keluar jalur',
                isi: 'Saat menjauh lebih dari ${_p.ambangKeluarJalurM} m',
                nilai: _p.peringatanKeluarJalur,
                onChanged: (v) => _ubah(_p.copyWith(peringatanKeluarJalur: v)),
              ),
              if (_p.peringatanKeluarJalur)
                _BarisAmbang(
                  nilai: _p.ambangKeluarJalurM,
                  onChanged: (v) => _ubah(_p.copyWith(ambangKeluarJalurM: v)),
                ),
              _BarisSaklar(
                judul: 'Percabangan jalur',
                isi: '${_p.jarakPercabanganM} m sebelum persimpangan',
                nilai: _p.peringatanPercabangan,
                onChanged: (v) => _ubah(_p.copyWith(peringatanPercabangan: v)),
              ),
            ],
          ),

          // ── Perekaman GPS ────────────────────────────────────────
          const LabelSeksi('Interval perekaman GPS'),
          GrupDaftar(
            children: [
              for (final i in IntervalGps.values)
                _BarisPilihan(
                  judul: i.label,
                  isi: switch (i) {
                    IntervalGps.presisi => 'Posisi diperbarui paling sering. Paling boros baterai.',
                    IntervalGps.hemat => 'Seimbang untuk pendakian sehari-hari.',
                    IntervalGps.ultra => 'Untuk baterai menipis. Belokan pendek bisa terlewat.',
                  },
                  dipilih: _p.interval == i,
                  onTap: () => _ubah(_p.copyWith(interval: i)),
                ),
            ],
          ),

          // ── Koordinat ────────────────────────────────────────────
          const LabelSeksi('Format koordinat'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<FormatKoordinat>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.touch - 8),
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.inkVariant,
                selectedBackgroundColor: AppColors.navy,
                selectedForegroundColor: AppColors.white,
                side: const BorderSide(color: AppColors.border),
                textStyle: AppTypography.bodyMd.w(600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
              ),
              segments: [for (final f in FormatKoordinat.values) ButtonSegment(value: f, label: Text(f.label))],
              selected: {_p.format},
              onSelectionChanged: (s) => _ubah(_p.copyWith(format: s.first)),
            ),
          ),

          // ── Sensor ───────────────────────────────────────────────
          const LabelSeksi('Sensor perangkat'),
          const _StatusSensor(),

          // ── Peta offline ─────────────────────────────────────────
          const LabelSeksi('Peta offline'),
          GrupDaftar(
            children: [
              BarisDaftar(
                judul: 'Tersimpan di perangkat',
                akhir: Text(
                  '${paket.length + satelit.length} paket · $terpakai MB',
                  style: AppTypography.bodyMd.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              for (final g in paket)
                _BarisPaket(
                  judul: _singkat(g.nama),
                  isi: g.adaDataJalur
                      ? 'Standar · ${g.ukuranPaketMb} MB · ${g.jumlahJalur} jalur'
                      : 'Standar · ${g.ukuranPaketMb} MB',
                  tooltip: 'Hapus paket ${g.nama}',
                  onHapus: () => _hapusPaket(g),
                ),
              for (final (gunung, id, sat) in satelit)
                _BarisPaket(
                  judul: _singkat(gunung?.nama ?? id),
                  isi: 'Satelit & 3D · ${sat.mb} MB',
                  tooltip: 'Hapus paket satelit ${gunung?.nama ?? id}',
                  onHapus: () => _hapusSatelit(id, gunung?.nama ?? id, sat.mb),
                ),
              BarisDaftar(
                judul: 'Bersihkan cache peta sementara',
                warnaJudul: AppColors.navy,
                onTap: _bersihkanCache,
              ),
            ],
          ),
          CatatanGrup(
            [
              'Membersihkan cache hanya menghapus tile yang tersimpan saat menjelajah online. '
                  'Paket yang sudah diunduh tetap aman.',
              // Bukti peta lama (MapLibre/OpenStreetMap) sudah dibuang saat pembaruan ke Mapbox.
              if (petaLama case final dihapus?)
                dihapus > 0
                    ? 'Peta lama (OpenStreetMap) sudah dihapus · ${(dihapus / (1024 * 1024)).toStringAsFixed(1)} MB dibebaskan.'
                    : 'Tidak ada sisa peta lama (OpenStreetMap) di perangkat.',
            ].join('\n\n'),
          ),

          // ── Darurat ──────────────────────────────────────────────
          const LabelSeksi('Darurat'),
          GrupDaftar(
            children: [
              BarisDaftar(
                judul: 'Kontak darurat',
                isi: 'Basecamp, SAR & 112',
                akhir: const Icon(Symbols.chevron_right, color: AppColors.outline, size: 22),
                onTap: () => context.push(Routes.darurat),
              ),
            ],
          ),
          const CatatanGrup(
            'SMS lokasi dikirim manual dari layar Darurat: aplikasi menyiapkan teks berisi koordinatmu, '
            'kamu memilih penerima dan menekan kirim. Android tidak mengizinkan SMS otomatis di latar.',
          ),

          const SizedBox(height: AppSpacing.lg),
          Center(child: Text('RopReny Maps 1.0.0', style: AppTypography.bodySm.c(AppColors.telemetryGray))),
        ],
      ),
    );
  }
}

/// Status sensor yang sebenarnya di HP ini (bukan teks tetap): kompas & sumber ketinggian.
class _StatusSensor extends ConsumerWidget {
  const _StatusSensor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kompas = ref.watch(arahProvider);
    final tekanan = ref.watch(tekananProvider);
    final tinggi = ref.watch(ketinggianProvider);
    final adaBarometer = tekanan.value != null;
    final teksKompas = kompas.isLoading && !kompas.hasValue
        ? 'Memeriksa…'
        : kompas.value != null
        ? 'Aktif'
        : 'Tidak tersedia · arah dihitung dari gerak GPS';
    final teksTinggi = switch (tinggi.sumber) {
      'Barometer + GPS' => 'Barometer, dikalibrasi GPS',
      'Barometer (ISA)' => 'Barometer · menunggu GPS akurat untuk kalibrasi',
      'GPS' => 'Dari GPS${adaBarometer ? '' : ' · HP tanpa barometer'}',
      _ => adaBarometer ? 'Barometer aktif' : 'Menunggu sinyal GPS',
    };
    return GrupDaftar(
      children: [
        BarisDaftar(judul: 'Kompas', isi: teksKompas),
        BarisDaftar(judul: 'Ketinggian', isi: teksTinggi),
      ],
    );
  }
}

// ── Baris khusus Pengaturan ──────────────────────────────────────────────

class _BarisSaklar extends StatelessWidget {
  const _BarisSaklar({required this.judul, required this.isi, required this.nilai, required this.onChanged});

  final String judul;
  final String isi;
  final bool nilai;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: BarisDaftar(
      judul: judul,
      isi: isi,
      onTap: () => onChanged(!nilai),
      akhir: Switch(value: nilai, onChanged: onChanged),
    ),
  );
}

/// Penggeser jarak ambang keluar jalur (20–100 m), tampil di bawah saklarnya.
class _BarisAmbang extends StatelessWidget {
  const _BarisAmbang({required this.nilai, required this.onChanged});

  final int nilai;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xs),
    child: Row(
      children: [
        Text('20 m', style: AppTypography.bodySm),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.navy,
              thumbColor: AppColors.navy,
              inactiveTrackColor: AppColors.surfaceHigh,
              overlayColor: AppColors.navy.withValues(alpha: 0.08),
              valueIndicatorColor: AppColors.navy,
            ),
            child: Slider(
              value: nilai.toDouble(),
              min: 20,
              max: 100,
              divisions: 8,
              label: '$nilai m',
              semanticFormatterCallback: (v) => 'Ambang keluar jalur ${v.round()} meter',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ),
        Text('100 m', style: AppTypography.bodySm),
      ],
    ),
  );
}

/// Satu opsi dalam daftar pilihan tunggal; tanda centang di kanan untuk yang aktif.
class _BarisPilihan extends StatelessWidget {
  const _BarisPilihan({required this.judul, required this.isi, required this.dipilih, required this.onTap});

  final String judul;
  final String isi;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: dipilih,
    inMutuallyExclusiveGroup: true,
    child: BarisDaftar(
      judul: judul,
      isi: isi,
      onTap: onTap,
      akhir: SizedBox(
        width: 40,
        child: dipilih ? const Icon(Symbols.check, color: AppColors.navy, size: 22, weight: 600) : null,
      ),
    ),
  );
}

/// Paket peta di perangkat dengan tombol hapus.
class _BarisPaket extends StatelessWidget {
  const _BarisPaket({required this.judul, required this.isi, required this.tooltip, required this.onHapus});

  final String judul;
  final String isi;
  final String tooltip;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) => BarisDaftar(
    judul: judul,
    isi: isi,
    akhir: IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints.tightFor(width: AppSpacing.touch - 8, height: AppSpacing.touch - 8),
      onPressed: onHapus,
      icon: const Icon(Symbols.delete, color: AppColors.red, size: 22),
    ),
  );
}
