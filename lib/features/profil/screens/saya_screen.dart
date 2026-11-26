import 'package:flutter/material.dart';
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
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/db/database.dart';
import '../../../data/providers.dart';
import '../../pendakian/ringkasan_provider.dart';
import '../../pendakian/screens/ringkasan_screen.dart' show tanggalPendek;

/// Nama pendaki, disimpan lokal (akun & sinkronisasi menyusul).
final namaProfilProvider = NotifierProvider<NamaProfilNotifier, String>(NamaProfilNotifier.new);

class NamaProfilNotifier extends Notifier<String> {
  @override
  String build() => ref.read(sharedPreferencesProvider).getString('profil.nama') ?? 'Pendaki RopReny';

  Future<void> ubah(String nama) async {
    state = nama;
    await ref.read(sharedPreferencesProvider).setString('profil.nama', nama);
  }
}

/// Layar 18 — Saya: profil, statistik seumur hidup, paket peta, riwayat pendakian.
class SayaScreen extends ConsumerWidget {
  const SayaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paket = ref.watch(daftarGunungProvider).where((g) => g.siapOffline).toList();
    final ukuran = paket.fold(0, (s, g) => s + g.ukuranPaketMb);
    final riwayat = ref.watch(riwayatProvider).value ?? const <Track>[];

    return Scaffold(
      appBar: const TabAppBar(title: 'Saya'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
        children: [
          Text(
            'Profil pendaki, akumulasi statistik ketinggian, dan riwayat ekspedisi',
            style: AppTypography.bodyMd.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.md),
          _KartuProfil(jumlahPendakian: riwayat.length),
          const SizedBox(height: AppSpacing.md),
          _KartuStatistik(riwayat: riwayat),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: const Icon(Symbols.offline_pin, color: AppColors.navy, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: paket.isEmpty ? AppColors.outline : AppColors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text('${paket.length} Peta Terunduh', style: AppTypography.headlineSm),
                        ],
                      ),
                      Text(
                        paket.isEmpty ? 'Unduh paket sebelum berangkat' : '± $ukuran MB • Siap navigasi offline',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => context.push(Routes.pilihGunung),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(72, 48)),
                  child: const Text('Kelola'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Icon(Symbols.history_edu, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(child: Text('Riwayat Pendakian', style: AppTypography.headlineSm)),
              Text('Terbaru', style: AppTypography.bodySm.c(AppColors.ink)),
            ],
          ),
          const SizedBox(height: 12),
          if (riwayat.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
              child: Column(
                children: [
                  const Icon(Symbols.hiking, size: 36, color: AppColors.inkVariant),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada pendakian tercatat. Tekan "Mulai Rekam" di layar Peta saat mulai mendaki.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMd,
                  ),
                ],
              ),
            )
          else
            for (final (i, t) in riwayat.indexed) ...[
              _KartuRiwayat(track: t, detail: i == 0, onTap: () => context.push(Routes.riwayatDetail('${t.id}'))),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _KartuProfil extends ConsumerWidget {
  const _KartuProfil({required this.jumlahPendakian});

  final int jumlahPendakian;

  Future<void> _ubahNama(BuildContext context, WidgetRef ref) async {
    final c = TextEditingController(text: ref.read(namaProfilProvider));
    final nama = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama pendaki'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Nama kamu'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(d, c.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (nama != null && nama.isNotEmpty) await ref.read(namaProfilProvider.notifier).ubah(nama);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = ref.watch(namaProfilProvider);
    final inisial = nama.trim().split(RegExp(r'\s+')).take(2).map((s) => s.isEmpty ? '' : s[0].toUpperCase()).join();
    final tingkat = jumlahPendakian >= 10
        ? 'Pendaki Berpengalaman'
        : jumlahPendakian >= 3
        ? 'Pendaki Rutin'
        : 'Pendaki Pemula';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.navy,
                child: Text(inisial, style: AppTypography.headlineMd.c(AppColors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama, style: AppTypography.headlineSm.copyWith(fontSize: 21)),
                    const SizedBox(height: 6),
                    StatusChip(label: tingkat, icon: Symbols.verified),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Pengaturan',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.card,
                  minimumSize: const Size(AppSpacing.touch, AppSpacing.touch),
                ),
                onPressed: () => context.push(Routes.pengaturan),
                icon: const Icon(Symbols.settings, color: AppColors.navy),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SoftButton(label: 'Ubah Nama Pendaki', icon: Symbols.edit, onPressed: () => _ubahNama(context, ref)),
        ],
      ),
    );
  }
}

class _KartuStatistik extends StatelessWidget {
  const _KartuStatistik({required this.riwayat});

  final List<Track> riwayat;

  @override
  Widget build(BuildContext context) {
    final gunung = riwayat.map((t) => t.gunungId).whereType<String>().toSet().length;
    final jarak = riwayat.fold(0.0, (s, t) => s + t.jarakM) / 1000;
    final naik = riwayat.fold(0.0, (s, t) => s + t.naikM);
    final aman = riwayat.where((t) => t.jumlahPeringatan == 0).length;

    Widget sel(String label, String nilai, String unit, {Color warna = AppColors.white}) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.8))),
          const SizedBox(height: 4),
          FittedBox(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: nilai, style: AppTypography.telemetryLg.c(warna)),
                  TextSpan(text: ' $unit', style: AppTypography.bodySm.c(AppColors.white.withValues(alpha: 0.85))),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.card),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Symbols.landscape, color: AppColors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('STATISTIK EKSPEDISI', style: AppTypography.labelMd.c(AppColors.white))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.12), borderRadius: AppRadius.pill),
                child: Text('${riwayat.length} Pendakian', style: AppTypography.bodySm.c(AppColors.white)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: sel('GUNUNG DIDAKI', '$gunung', 'Gunung')),
              const SizedBox(width: 8),
              Expanded(child: sel('TOTAL JARAK', Fmt.desimal(jarak), 'km')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: sel('TOTAL ELEVASI', '+${Fmt.ribuan(naik.round())}', 'm', warna: AppColors.orangeSoft)),
              const SizedBox(width: 8),
              Expanded(
                child: sel(
                  'TANPA DEVIASI',
                  riwayat.isEmpty ? '-' : '${(aman * 100 / riwayat.length).round()}%',
                  'Rasio',
                  warna: AppColors.greenOnDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KartuRiwayat extends ConsumerWidget {
  const _KartuRiwayat({required this.track, required this.detail, required this.onTap});

  final Track track;
  final bool detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunung = track.gunungId == null ? null : ref.watch(gunungProvider(track.gunungId!));
    final jalur = track.jalurNaikId == null ? null : ref.watch(jalurProvider(track.jalurNaikId!));
    final durasi = (track.selesai ?? track.mulai).difference(track.mulai);

    Widget kolom(String label, String nilai, String? unit, {Color warna = AppColors.ink}) => Expanded(
      child: Column(
        children: [
          Text(label, style: AppTypography.bodySm),
          const SizedBox(height: 2),
          FittedBox(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: nilai, style: AppTypography.telemetryMd.c(warna)),
                  if (unit != null) TextSpan(text: ' $unit', style: AppTypography.bodySm),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Material(
      color: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusChip(
                    label: track.jumlahPeringatan == 0 ? 'Tuntas' : 'Tuntas • ${track.jumlahPeringatan} peringatan',
                    tone: track.jumlahPeringatan == 0 ? ChipTone.success : ChipTone.warning,
                    icon: Symbols.check_circle,
                  ),
                  const SizedBox(width: 10),
                  Text(tanggalPendek(track.mulai), style: AppTypography.bodySm.c(AppColors.ink)),
                  const Spacer(),
                  const Icon(Symbols.chevron_right, color: AppColors.inkVariant),
                ],
              ),
              const SizedBox(height: 8),
              Text(gunung?.nama ?? 'Rekaman bebas', style: AppTypography.headlineSm.copyWith(fontSize: 20)),
              if (gunung != null)
                Text(
                  '${Fmt.mdpl(gunung.ketinggian)}${jalur == null ? '' : ' • ${jalur.namaLengkap}'}',
                  style: AppTypography.labelMd.copyWith(color: AppColors.orangeInk, letterSpacing: 0),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      kolom('Jarak', Fmt.desimal(track.jarakM / 1000), 'km'),
                      const VerticalDivider(width: 1),
                      kolom('Durasi', formatDurasi(durasi), null),
                      const VerticalDivider(width: 1),
                      kolom('Elevasi', '+${Fmt.ribuan(track.naikM.round())}', 'm', warna: AppColors.orangeInk),
                    ],
                  ),
                ),
              ),
              if (detail) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat detail ekspedisi',
                        style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.navy, letterSpacing: 0),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Symbols.arrow_forward, size: 18, color: AppColors.navy),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
