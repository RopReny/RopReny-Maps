import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/daftar_grup.dart';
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

//// Layar 18 — Saya: profil, statistik seumur hidup, paket peta, riwayat pendakian.
class SayaScreen extends ConsumerWidget {
  const SayaScreen({super.key});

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
    final paket = ref.watch(daftarGunungProvider).where((g) => g.siapOffline).toList();
    final ukuran = paket.fold(0, (s, g) => s + g.ukuranPaketMb);
    final riwayat = ref.watch(riwayatProvider).value ?? const <Track>[];
    final nama = ref.watch(namaProfilProvider);

    return Scaffold(
      appBar: const TabAppBar(title: 'Saya'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
        children: [
          _Profil(nama: nama, jumlahPendakian: riwayat.length),
          const LabelSeksi('Statistik'),
          _Statistik(riwayat: riwayat),
          const LabelSeksi('Peta offline'),
          GrupDaftar(
            children: [
              BarisDaftar(
                judul: paket.isEmpty ? 'Belum ada peta diunduh' : '${paket.length} peta di perangkat',
                isi: paket.isEmpty ? 'Unduh sebelum berangkat agar navigasi jalan tanpa sinyal' : '$ukuran MB',
                panah: true,
                onTap: () => context.push(Routes.pilihGunung),
              ),
            ],
          ),
          const LabelSeksi('Riwayat pendakian'),
          if (riwayat.isEmpty)
            const GrupDaftar(
              children: [
                BarisDaftar(
                  judul: 'Belum ada pendakian',
                  isi: 'Tekan "Mulai Rekam" di layar Peta saat mulai mendaki.',
                ),
              ],
            )
          else
            GrupDaftar(
              children: [
                for (final t in riwayat)
                  _BarisRiwayat(track: t, onTap: () => context.push(Routes.riwayatDetail('${t.id}'))),
              ],
            ),
          const LabelSeksi('Akun'),
          GrupDaftar(
            children: [
              BarisDaftar(judul: 'Nama pendaki', isi: nama, panah: true, onTap: () => _ubahNama(context, ref)),
              BarisDaftar(judul: 'Pengaturan', panah: true, onTap: () => context.push(Routes.pengaturan)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Profil extends StatelessWidget {
  const _Profil({required this.nama, required this.jumlahPendakian});

  final String nama;
  final int jumlahPendakian;

  @override
  Widget build(BuildContext context) {
    final inisial = nama.trim().split(RegExp(r'\s+')).take(2).map((s) => s.isEmpty ? '' : s[0].toUpperCase()).join();
    final tingkat = jumlahPendakian >= 10
        ? 'Pendaki berpengalaman'
        : jumlahPendakian >= 3
        ? 'Pendaki rutin'
        : 'Pendaki pemula';
    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.navy,
          child: Text(inisial, style: AppTypography.headlineSm.c(AppColors.white)),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nama, style: AppTypography.headlineMd.c(AppColors.ink).copyWith(fontSize: 22)),
              const SizedBox(height: 2),
              Text('$tingkat · $jumlahPendakian pendakian', style: AppTypography.bodyMd),
            ],
          ),
        ),
      ],
    );
  }
}

class _Statistik extends StatelessWidget {
  const _Statistik({required this.riwayat});

  final List<Track> riwayat;

  @override
  Widget build(BuildContext context) {
    final gunung = riwayat.map((t) => t.gunungId).whereType<String>().toSet().length;
    final jarak = riwayat.fold(0.0, (s, t) => s + t.jarakM) / 1000;
    final naik = riwayat.fold(0.0, (s, t) => s + t.naikM);
    final aman = riwayat.where((t) => t.jumlahPeringatan == 0).length;
    return GrupDaftar(
      children: [
        DeretAngka(
          item: [
            ('Gunung didaki', '$gunung', null),
            ('Total jarak', Fmt.desimal(jarak), 'km'),
          ],
        ),
        DeretAngka(
          item: [
            ('Total naik', '+${Fmt.ribuan(naik.round())}', 'm'),
            ('Tanpa keluar jalur', riwayat.isEmpty ? '–' : '${(aman * 100 / riwayat.length).round()}%', null),
          ],
        ),
      ],
    );
  }
}

class _BarisRiwayat extends ConsumerWidget {
  const _BarisRiwayat({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunung = track.gunungId == null ? null : ref.watch(gunungProvider(track.gunungId!));
    final jalur = track.jalurNaikId == null ? null : ref.watch(jalurProvider(track.jalurNaikId!));
    final durasi = (track.selesai ?? track.mulai).difference(track.mulai);
    final peringatan = track.jumlahPeringatan == 0 ? '' : ' · ${track.jumlahPeringatan} peringatan';
    return BarisDaftar(
      judul: gunung?.nama ?? 'Rekaman bebas',
      isi: [
        [tanggalPendek(track.mulai), ?jalur?.namaLengkap].join(' · '),
        '${Fmt.desimal(track.jarakM / 1000)} km · ${formatDurasi(durasi)} · '
            '+${Fmt.ribuan(track.naikM.round())} m$peringatan',
      ].join('\n'),
      panah: true,
      onTap: onTap,
    );
  }
}
