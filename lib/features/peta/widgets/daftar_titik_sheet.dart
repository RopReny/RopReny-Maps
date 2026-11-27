import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../data/db/database.dart';
import '../../../data/providers.dart';
import '../../navigasi/sensor_providers.dart';
import '../map/penanda_peta.dart';
import '../peta_state.dart';

/// Daftar titik yang ditandai di satu gunung: lihat & hapus (bisa diurungkan) agar bisa ditandai ulang.
Future<void> showDaftarTitikSheet(BuildContext context, {required String gunungId}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => FractionallySizedBox(heightFactor: 0.75, child: _DaftarTitik(gunungId: gunungId)),
);

class _DaftarTitik extends ConsumerWidget {
  const _DaftarTitik({required this.gunungId});

  final String gunungId;

  Future<void> _hapus(BuildContext context, WidgetRef ref, Waypoint w) async {
    final db = ref.read(databaseProvider);
    await db.hapusWaypoint(w.id);
    if (!context.mounted) return;
    final pesan = ScaffoldMessenger.of(context);
    pesan.hideCurrentSnackBar();
    final hasil = await pesan
        .showSnackBar(
          SnackBar(
            content: Text('${w.nama} dihapus.'),
            action: SnackBarAction(label: 'Urungkan', onPressed: () {}),
          ),
        )
        .closed;
    if (hasil == SnackBarClosedReason.action) {
      await db.simpanWaypoint(w.toCompanion(true));
    } else if (!kIsWeb && w.fotoPath != null) {
      // Foto ikut dihapus setelah tidak bisa diurungkan lagi.
      try {
        await File(w.fotoPath!).delete();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunung = ref.watch(gunungProvider(gunungId));
    final titik = ref.watch(titikGunungProvider(gunungId));
    final posisi = ref.watch(posisiProvider).value?.titik;
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // Builder: konteks di dalam Scaffold lembar ini, agar snackbar "Urungkan" tampil di lembar,
        // bukan di layar di belakangnya.
        body: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Titik Tersimpan', style: AppTypography.headlineSm),
                    Text(
                      '${gunung?.nama ?? gunungId} · ${titik.length} titik. Hapus titik yang salah tempat, '
                      'lalu tandai ulang di lokasi yang benar.',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: titik.isEmpty
                    ? Center(
                        child: Padding(
                          padding: AppSpacing.pagePadding,
                          child: Text(
                            'Belum ada titik di gunung ini.',
                            style: AppTypography.bodyMd,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: titik.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                        itemBuilder: (_, i) {
                          final w = titik[i];
                          final g = gayaWaypoint(w.kategori);
                          final kategori = KategoriTitik.dariNama(w.kategori).label;
                          final jarak = posisi == null ? null : Geo.jarak(posisi, LatLon(w.lat, w.lon));
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: g.warna,
                              foregroundColor: AppColors.white,
                              child: Icon(g.ikon, size: 20),
                            ),
                            title: Text(w.nama, style: AppTypography.titleMd),
                            subtitle: Text(
                              [
                                kategori,
                                if (w.elevasi != null) Fmt.mdpl(w.elevasi!.round()),
                                if (jarak != null) '${Fmt.km(jarak / 1000)} dari sini',
                              ].join(' · '),
                              style: AppTypography.bodySm,
                            ),
                            trailing: IconButton(
                              tooltip: 'Hapus ${w.nama}',
                              icon: const Icon(Symbols.delete, color: AppColors.red),
                              onPressed: () => _hapus(context, ref, w),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
