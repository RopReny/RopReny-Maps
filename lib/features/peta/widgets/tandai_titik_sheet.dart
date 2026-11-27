import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/db/database.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../../profil/pengaturan_state.dart';
import '../map/penanda_peta.dart';
import '../peta_state.dart';
import 'daftar_titik_sheet.dart';
import '../../navigasi/navigasi_provider.dart' show gunungAktifDefault;
import '../../jalur/rencana_state.dart';
import '../../../core/geo/koordinat.dart';
import '../../../data/providers.dart';

/// Layar 11 — Tandai Titik (bottom sheet). Mengembalikan `true` bila titik disimpan.
Future<bool?> showTandaiTitikSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: const FractionallySizedBox(heightFactor: 0.92, child: TandaiTitikSheet()),
    ),
  );
}

class TandaiTitikSheet extends ConsumerStatefulWidget {
  const TandaiTitikSheet({super.key});

  @override
  ConsumerState<TandaiTitikSheet> createState() => _TandaiTitikSheetState();
}

class _TandaiTitikSheetState extends ConsumerState<TandaiTitikSheet> {
  var _kategori = KategoriTitik.pos;
  final _nama = TextEditingController();
  final _catatan = TextEditingController();
  String? _foto;
  bool _menyimpan = false;

  @override
  void dispose() {
    _nama.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 75, maxWidth: 1600);
      if (x == null) return;
      // Salin ke folder aplikasi agar tetap ada walau galeri dibersihkan.
      var path = x.path;
      if (!kIsWeb) {
        final dir = await getApplicationDocumentsDirectory();
        final tujuan = File('${dir.path}/waypoint_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await File(x.path).copy(tujuan.path);
        path = tujuan.path;
      }
      setState(() => _foto = path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kamera tidak tersedia: $e')));
      }
    }
  }

  /// Gunung yang sedang dibuka di peta: titik disimpan & hanya tampil di gunung ini.
  String get _gunungId => ref.read(gunungDiPetaProvider) ?? gunungAktifDefault;

  /// "Pos 3" = pos ke-3 di rekaman ini (atau di semua titik bila tidak merekam); kategori lain memakai labelnya.
  Future<String> _namaBawaan() async {
    if (_kategori != KategoriTitik.pos) return _kategori.label;
    final trackId = ref.read(rekamanProvider).trackId;
    final db = ref.read(databaseProvider);
    final titik = trackId == null ? ref.read(titikGunungProvider(_gunungId)) : await db.waypointTrack(trackId);
    return 'Pos ${titik.where((w) => w.kategori == KategoriTitik.pos.name).length + 1}';
  }

  Future<void> _simpan() async {
    final posisi = ref.read(posisiProvider).value;
    if (posisi == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Posisi GPS belum tersedia.')));
      return;
    }
    setState(() => _menyimpan = true);
    final nama = _nama.text.trim().isEmpty ? await _namaBawaan() : _nama.text.trim();
    await ref
        .read(databaseProvider)
        .simpanWaypoint(
          WaypointsCompanion.insert(
            trackId: Value(ref.read(rekamanProvider).trackId),
            gunungId: Value(_gunungId),
            nama: nama,
            kategori: _kategori.name,
            catatan: Value(_catatan.text.trim()),
            lat: posisi.titik.lat,
            lon: posisi.titik.lon,
            elevasi: Value(ref.read(ketinggianProvider).meter ?? posisi.elevasi),
            fotoPath: Value(_foto),
            dibuat: DateTime.now(),
          ),
        );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tandai Titik Penting', style: AppTypography.headlineSm.copyWith(fontSize: 20)),
                        const SizedBox(height: 2),
                        Text(
                          'Simpan pos, basecamp, mata air, area camp, titik sinyal, atau bahaya di posisimu sekarang. '
                          'Saat merekam, titik ini menjadi pos jalur.',
                          style: AppTypography.bodyMd,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Symbols.close),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _GnssCard(),
              const SizedBox(height: 10),
              _TitikTersimpan(gunungId: _gunungId),
              const SizedBox(height: AppSpacing.lg),
              const _Label('Kategori Titik Penting'),
              const SizedBox(height: 10),
              // Semua kategori terlihat sekaligus (bukan baris geser yang menyembunyikan sebagian).
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in KategoriTitik.values)
                    () {
                      final aktif = k == _kategori;
                      final ikon = gayaWaypoint(k.name).ikon;
                      return ChoiceChip(
                        selected: aktif,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _kategori = k),
                        avatar: Icon(
                          ikon,
                          size: 18,
                          color: aktif ? AppColors.white : (k == KategoriTitik.bahaya ? AppColors.red : AppColors.ink),
                        ),
                        label: Text(k.label),
                        labelStyle: AppTypography.labelMd.copyWith(
                          fontSize: 14,
                          letterSpacing: 0,
                          color: aktif ? AppColors.white : AppColors.ink,
                        ),
                      );
                    }(),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const _Label('Nama Titik'),
              const SizedBox(height: 8),
              TextField(
                controller: _nama,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _kategori == KategoriTitik.pos
                      ? 'Kosong = otomatis Pos 1, Pos 2, …'
                      : 'mis. ${_kategori.label} kiri lembah',
                  fillColor: AppColors.card,
                  suffixIcon: const Icon(Symbols.edit, color: AppColors.inkVariant),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _Label('Catatan Lapangan'),
              const SizedBox(height: 8),
              TextField(
                controller: _catatan,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Kondisi, debit air, patokan arah…',
                  fillColor: AppColors.card,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const _Label('Foto Lapangan (Opsional)'),
              const SizedBox(height: 8),
              _FotoCard(foto: _foto, onAmbil: _ambilFoto),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.greenSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    const Icon(Symbols.cloud_done, color: AppColors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Titik tersimpan di perangkat (offline) dan antre untuk sinkronisasi saat bersinyal.',
                        style: AppTypography.labelMd.copyWith(color: AppColors.green, letterSpacing: 0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 4),
            child: Column(
              children: [
                PrimaryButton(
                  label: _menyimpan ? 'Menyimpan…' : 'Simpan Titik',
                  leadingIcon: Symbols.save,
                  onPressed: _menyimpan ? null : _simpan,
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(minimumSize: const Size.fromHeight(AppSpacing.touch)),
                  child: const Text('Batal'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Ringkas: jumlah titik di gunung ini + jalan pintas ke daftar untuk menghapus / menandai ulang.
class _TitikTersimpan extends ConsumerWidget {
  const _TitikTersimpan({required this.gunungId});

  final String gunungId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(titikGunungProvider(gunungId)).length;
    final nama = ref.watch(gunungProvider(gunungId))?.nama ?? 'gunung ini';
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        leading: const Icon(Symbols.pin_drop, color: AppColors.navy),
        title: Text('$n titik tersimpan di $nama', style: AppTypography.titleMd.copyWith(fontSize: 15)),
        subtitle: Text('Lihat, hapus, atau tandai ulang', style: AppTypography.bodySm),
        trailing: const Icon(Symbols.chevron_right),
        onTap: () => showDaftarTitikSheet(context, gunungId: gunungId),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Text(teks.toUpperCase(), style: AppTypography.labelMd.c(AppColors.inkVariant));
}

class _GnssCard extends ConsumerWidget {
  const _GnssCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posisi = ref.watch(posisiProvider).value;
    final elev = ref.watch(ketinggianProvider).meter ?? posisi?.elevasi;
    final format = ref.watch(pengaturanProvider.select((p) => p.format));
    final akurasi = posisi?.akurasi;

    Widget kotak(String label, Widget nilai, String? ket) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.base)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: AppTypography.labelSm.c(AppColors.inkVariant)),
            const SizedBox(height: 4),
            nilai,
            if (ket != null) Text(ket, style: AppTypography.bodySm),
          ],
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Symbols.satellite_alt, color: posisi == null ? AppColors.telemetryGray : AppColors.green, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  posisi == null ? 'Mencari sinyal GNSS…' : 'GNSS Aktif',
                  style: AppTypography.labelMd.copyWith(
                    fontSize: 13,
                    color: posisi == null ? AppColors.telemetryGray : AppColors.green,
                    letterSpacing: 0,
                  ),
                ),
              ),
              if (posisi != null) const StatusChip(label: 'Terkunci', tone: ChipTone.success),
            ],
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                kotak(
                  'Koordinat',
                  Text(
                    posisi == null ? '--' : formatKoordinat(posisi.titik, format),
                    style: AppTypography.telemetrySm.copyWith(fontSize: 13, color: AppColors.ink),
                  ),
                  null,
                ),
                const SizedBox(width: 6),
                kotak(
                  'Elevasi',
                  Text(elev == null ? '--' : Fmt.ribuan(elev.round()), style: AppTypography.telemetryMd),
                  'mdpl',
                ),
                const SizedBox(width: 6),
                kotak(
                  'Akurasi GPS',
                  Text(
                    akurasi == null ? '--' : '±${Fmt.desimal(akurasi)} m',
                    style: AppTypography.telemetryMd.c(AppColors.orange),
                  ),
                  akurasi == null ? null : (akurasi <= 10 ? 'Presisi tinggi' : 'Presisi sedang'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FotoCard extends StatelessWidget {
  const _FotoCard({required this.foto, required this.onAmbil});

  final String? foto;
  final VoidCallback onAmbil;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.base),
            child: foto != null && !kIsWeb
                ? Image.file(File(foto!), width: 64, height: 64, fit: BoxFit.cover)
                : Container(
                    width: 64,
                    height: 64,
                    color: AppColors.surfaceHigh,
                    child: const Icon(Symbols.image, color: AppColors.inkVariant),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(foto == null ? 'Belum ada foto' : 'Foto tersimpan di perangkat', style: AppTypography.bodyMd),
          ),
          IconButton.outlined(
            tooltip: foto == null ? 'Ambil foto' : 'Ganti foto',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.white,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size(AppSpacing.touch, AppSpacing.touch),
            ),
            onPressed: onAmbil,
            icon: const Icon(Symbols.add_a_photo, color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}
