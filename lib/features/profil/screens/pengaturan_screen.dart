import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../pengaturan_state.dart';
import '../../../core/geo/koordinat.dart';

/// Layar 19 — Pengaturan: sensor & peringatan, paket peta offline, baterai & SMS darurat.
class PengaturanScreen extends ConsumerStatefulWidget {
  const PengaturanScreen({super.key});

  @override
  ConsumerState<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends ConsumerState<PengaturanScreen> {
  late Pengaturan _p = ref.read(pengaturanProvider);

  void _kembali() => context.canPop() ? context.pop() : context.go(Routes.saya);

  Future<void> _simpan() async {
    await ref.read(pengaturanProvider.notifier).simpan(_p);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengaturan disimpan.')));
    _kembali();
  }

  Future<void> _hapusPaket(Gunung g) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus peta ${g.nama}?'),
        content: Text(
          'Paket ${g.ukuranPaketMb} MB akan dihapus dari perangkat. Kamu perlu internet untuk mengunduhnya lagi.',
        ),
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
    if (ya == true) ref.read(daftarGunungProvider.notifier).hapus(g.id);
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

  @override
  Widget build(BuildContext context) {
    final paket = ref.watch(daftarGunungProvider).where((g) => g.siapOffline).toList();
    final terpakai = ref.watch(penyimpananTerpakaiProvider);
    final total = ref.watch(totalPenyimpananMbProvider);

    return Scaffold(
      appBar: BackTitleAppBar(title: 'Pengaturan', ios: true, onBack: _kembali),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
        children: [
          Text(
            'Konfigurasi sensor navigasi lapangan, sensitivitas deviasi, dan penyimpanan offline',
            style: AppTypography.bodyMd.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.md),
          const _JudulSeksi(Symbols.explore, 'Sensor & Presisi Navigasi'),
          _Seksi(
            children: [
              _Saklar(
                judul: 'Peringatan Keluar Jalur (Off-Route)',
                isi: '${_p.ambangKeluarJalurM} meter dari jalur',
                isiOranye: true,
                nilai: _p.peringatanKeluarJalur,
                onChanged: (v) => setState(() => _p = _p.copyWith(peringatanKeluarJalur: v)),
              ),
              if (_p.peringatanKeluarJalur)
                Slider(
                  value: _p.ambangKeluarJalurM.toDouble(),
                  min: 20,
                  max: 100,
                  divisions: 8,
                  label: '${_p.ambangKeluarJalurM} m',
                  onChanged: (v) => setState(() => _p = _p.copyWith(ambangKeluarJalurM: v.round())),
                ),
              _Saklar(
                judul: 'Peringatan Percabangan Jalur',
                isi: '${_p.jarakPercabanganM} meter sebelum junction',
                nilai: _p.peringatanPercabangan,
                onChanged: (v) => setState(() => _p = _p.copyWith(peringatanPercabangan: v)),
              ),
              const SizedBox(height: 12),
              Text('Interval Perekaman GPS', style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink)),
              const SizedBox(height: 8),
              DropdownButtonFormField<IntervalGps>(
                initialValue: _p.interval,
                isExpanded: true,
                icon: const Icon(Symbols.unfold_more),
                items: [
                  for (final i in IntervalGps.values)
                    DropdownMenuItem(
                      value: i,
                      child: Text(i.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _p = _p.copyWith(interval: v)),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Format Koordinat', style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<FormatKoordinat>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    backgroundColor: AppColors.surfaceHigh,
                    selectedBackgroundColor: AppColors.white,
                    selectedForegroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  segments: [for (final f in FormatKoordinat.values) ButtonSegment(value: f, label: Text(f.label))],
                  selected: {_p.format},
                  onSelectionChanged: (s) => setState(() => _p = _p.copyWith(format: s.first)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(color: AppColors.greenSoft, shape: BoxShape.circle),
                      child: const Icon(Symbols.tune, color: AppColors.green),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sensor Magnetik & Altimeter',
                            style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
                          ),
                          Text('Terkalibrasi otomatis via sensor barometer internal', style: AppTypography.bodySm),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const _JudulSeksi(Symbols.map, 'Manajemen Peta Offline'),
          _Seksi(
            children: [
              Row(
                children: [
                  Expanded(child: Text('Alokasi Memori Peta', style: AppTypography.bodyMd)),
                  Text(
                    '$terpakai MB / ${total ~/ 1024},00 GB',
                    style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: AppRadius.pill,
                child: LinearProgressIndicator(value: terpakai / total, minHeight: 8, color: AppColors.navy),
              ),
              const SizedBox(height: 12),
              if (paket.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Belum ada paket peta di perangkat.', style: AppTypography.bodyMd),
                ),
              for (final g in paket) ...[
                Container(
                  padding: const EdgeInsets.only(left: 14),
                  decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Row(
                    children: [
                      const Icon(Symbols.layers, color: AppColors.navy, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peta ${g.nama.replaceFirst('Gunung', 'Gn.')}',
                              style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink),
                            ),
                            Text(
                              g.adaDataJalur
                                  ? '${g.ukuranPaketMb} MB • ${g.jumlahJalur} jalur'
                                  : '${g.ukuranPaketMb} MB • peta dasar',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus paket ${g.nama}',
                        constraints: const BoxConstraints.tightFor(width: AppSpacing.touch, height: AppSpacing.touch),
                        onPressed: () => _hapusPaket(g),
                        icon: const Icon(Symbols.delete, color: AppColors.red),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SoftButton(
                label: 'Bersihkan Cache Peta Sementara',
                icon: Symbols.cleaning_services,
                onPressed: _bersihkanCache,
              ),
              const SizedBox(height: 6),
              Text(
                'Menghapus tile yang tersimpan saat menjelajah peta online. Paket peta yang sudah diunduh tidak ikut terhapus.',
                style: AppTypography.bodySm,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const _JudulSeksi(Symbols.sos, 'Kontak & SMS Darurat'),
          _Seksi(
            children: [
              Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: ListTile(
                  minTileHeight: AppSpacing.touch + 8,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                  leading: const Icon(Symbols.contact_emergency, color: AppColors.orangeInk),
                  title: Text(
                    'Kontak Darurat',
                    style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.ink),
                  ),
                  subtitle: Text('Basecamp, SAR & 112 · buka layar Darurat', style: AppTypography.bodySm),
                  trailing: const Icon(Symbols.chevron_right),
                  onTap: () => context.push(Routes.darurat),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'SMS lokasi darurat dikirim manual dari layar Darurat: aplikasi menyiapkan teks berisi koordinatmu, '
                'kamu yang memilih penerima dan menekan kirim. Android tidak mengizinkan aplikasi peta mengirim SMS '
                'otomatis di latar.',
                style: AppTypography.bodySm,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Center(child: Text('RopReny Maps v1.0.0 (Offline Build)', style: AppTypography.bodySm)),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(label: 'Simpan Pengaturan', leadingIcon: Symbols.check_circle, onPressed: _simpan),
      ),
    );
  }
}

class _JudulSeksi extends StatelessWidget {
  const _JudulSeksi(this.ikon, this.teks);

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(ikon, color: AppColors.navy, fill: 1),
        const SizedBox(width: 8),
        Text(teks.toUpperCase(), style: AppTypography.headlineSm.copyWith(letterSpacing: 0.5)),
      ],
    ),
  );
}

class _Seksi extends StatelessWidget {
  const _Seksi({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

class _Saklar extends StatelessWidget {
  const _Saklar({
    required this.judul,
    required this.isi,
    required this.nilai,
    required this.onChanged,
    this.isiOranye = false,
  });

  final String judul;
  final String isi;
  final bool nilai;
  final ValueChanged<bool> onChanged;
  final bool isiOranye;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!nilai),
      borderRadius: BorderRadius.circular(AppRadius.base),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(isi, style: AppTypography.bodySm.c(isiOranye ? AppColors.orangeInk : AppColors.inkVariant)),
                ],
              ),
            ),
            Switch(value: nilai, onChanged: onChanged),
          ],
        ),
      ),
    ),
  );
}
