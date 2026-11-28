import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/gpx/gpx.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/db/database.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../navigasi/navigasi_provider.dart';
import '../rencana_state.dart';
import '../../peta/peta_state.dart' show titikGunungProvider;
import '../widgets/titik_di_jalur.dart';
import '../perbarui_jalur.dart';
import '../../../data/jalur_pengguna.dart';
import '../widgets/saran_jalur_osm.dart';
import '../tambah_jalur.dart';
import '../../peta/widgets/ganti_peta_sheet.dart';
import '../../../data/models/gunung.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../features/segarkan_data.dart';

/// Layar 14 — Jalur: urutan pos & progres nyata di jalur yang sedang ditempuh,
/// plus impor GPX hasil survei (menjadikan jalur terverifikasi) dan ekspor GPX.
class JalurScreen extends ConsumerStatefulWidget {
  const JalurScreen({super.key});

  @override
  ConsumerState<JalurScreen> createState() => _JalurScreenState();
}

class _JalurScreenState extends ConsumerState<JalurScreen> {
  String? _dipilih;

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _imporGpx(Jalur jalur) async {
    final file = await ref.read(pemilihBerkasProvider)();
    if (file == null) return;
    try {
      final gpx = Gpx.parse(file.isi);
      final titik = Gpx.sederhanakan(gpx.titik);
      if (titik.length < 2) {
        _snack('Berkas tidak berisi lintasan (trkpt/rtept).');
        return;
      }
      final db = ref.read(databaseProvider);
      for (final lama in ref.read(jalurImporProvider).value ?? const <JalurImporData>[]) {
        if (lama.jalurId == jalur.id) await db.hapusJalurImpor(lama.id);
      }
      await db.simpanJalurImpor(
        JalurImporCompanion.insert(
          jalurId: jalur.id,
          nama: gpx.nama ?? file.nama,
          titik: titik.map((t) => '${t.titik.lat},${t.titik.lon},${t.elevasi ?? ''}').join(';'),
          dibuat: DateTime.now(),
        ),
      );
      _snack('${titik.length} titik diimpor. ${jalur.namaLengkap} kini terverifikasi.');
    } catch (e) {
      _snack('Gagal membaca GPX: $e');
    }
  }

  Future<void> _hapusGpx(Jalur jalur) async {
    final db = ref.read(databaseProvider);
    for (final j in ref.read(jalurImporProvider).value ?? const <JalurImporData>[]) {
      if (j.jalurId == jalur.id) await db.hapusJalurImpor(j.id);
    }
    _snack('GPX dihapus. ${jalur.namaLengkap} kembali memakai garis perkiraan.');
  }

  Future<void> _eksporGpx(Jalur jalur) async {
    final xml = Gpx.buat(
      nama: '${jalur.namaLengkap} (${jalur.kode})',
      titik: [for (final t in jalur.geometri) TitikGpx(t)],
      waypoint: [
        for (final p in jalur.pos)
          if (p.lokasi != null) WaypointGpx(p.lokasi!, p.nama, elevasi: p.elevasi.toDouble(), catatan: p.deskripsi),
      ],
    );
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/jalur_${jalur.id}.gpx');
    await f.writeAsString(xml);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'application/gpx+xml')],
        subject: jalur.namaLengkap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Gunung yang sedang dipilih (bisa belum ada jalurnya), bukan hanya gunung rencana terakhir.
    final gunungIdDipilih = ref.watch(gunungDiPetaProvider);
    final appBar = TabAppBar(
      title: 'Jalur Pendakian',
      onTitleTap: () => showGantiPetaSheet(context),
      titleTapLabel: 'Ganti gunung atau jalur',
    );
    if (gunungIdDipilih == null) {
      return Scaffold(
        appBar: appBar,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Belum ada jalur dipilih',
                  style: AppTypography.headlineSm.c(AppColors.ink),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih gunung lalu jalur yang akan kamu lalui. Urutan pos, mata air, dan progres '
                  'pendakian akan tampil di sini.',
                  style: AppTypography.bodyMd,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(label: 'Pilih Gunung & Jalur', onPressed: () => context.go(Routes.pilihGunung)),
              ],
            ),
          ),
        ),
      );
    }
    final gunungId = gunungIdDipilih;
    final semua = ref.watch(jalurGunungProvider(gunungId));
    final gunung = ref.watch(gunungProvider(gunungId));
    final aktif = ref.watch(jalurAktifProvider);
    final nav = ref.watch(navigasiProvider);
    if (gunung == null) {
      return Scaffold(
        appBar: appBar,
        body: Center(child: Text('Pilih gunung dulu.', style: AppTypography.bodyMd)),
      );
    }
    if (semua.isEmpty) {
      return Scaffold(
        appBar: appBar,
        body: _JalurKosong(gunung: gunung, onTersimpan: (id) => setState(() => _dipilih = id)),
      );
    }
    bool ada(String? id) => id != null && semua.any((j) => j.id == id);
    final id = ada(_dipilih) ? _dipilih! : (ada(aktif?.jalur.id) ? aktif!.jalur.id : semua.first.id);
    final jalur = ref.watch(jalurLengkapProvider(id)) ?? semua.first;
    final ditempuh = aktif?.jalur.id == jalur.id && nav != null && nav.jarakKeJalurM < 2000;

    final sepanjangPosAktif = {for (final p in aktif?.pos ?? const <PosDiJalur>[]) p.pos.nama: p.sepanjangM};

    // Titik yang ditandai pendaki disisipkan ke urutan pos menurut letaknya di sepanjang jalur.
    final letak = letakkanTitik(jalur, ref.watch(titikGunungProvider(gunungId)));
    final urutan = <(double, int, Object)>[
      for (final (i, p) in jalur.pos.indexed) (sepanjangPos(p, jalur.geometri), i, p),
      for (final (i, t) in letak.diJalur.indexed) (t.sepanjangM, 1000 + i, t),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    final namaTarget = nav?.posBerikut?.pos.nama;
    _Status status(PosPendakian p) {
      if (!ditempuh) return _Status.nanti;
      if (p.nama == namaTarget) return _Status.target;
      final s = sepanjangPosAktif[p.nama];
      return s != null && s <= nav.sepanjangM + 15 ? _Status.selesai : _Status.nanti;
    }

    return Scaffold(
      appBar: appBar,
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
          children: [
            Text(gunung.nama, style: AppTypography.headlineSm.c(AppColors.ink)),
            Text(Fmt.mdpl(gunung.ketinggian), style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: semua.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final j = semua[i];
                  final terpilih = j.id == jalur.id;
                  return ChoiceChip(
                    selected: terpilih,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _dipilih = j.id),
                    avatar: TrailDot(kode: j.kode, size: 18),
                    label: Text(j.nama),
                    selectedColor: AppColors.white,
                    backgroundColor: AppColors.white,
                    side: BorderSide(color: terpilih ? AppColors.trail(j.kode) : AppColors.border, width: terpilih ? 2 : 1),
                    labelStyle: AppTypography.bodyMd.w(terpilih ? 600 : 500).c(AppColors.ink),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _RuteCard(
              jalur: jalur,
              ditempuh: ditempuh,
              progres: ditempuh ? nav.persen : 0,
              posisiTeks: ditempuh
                  ? (nav.posSebelum == null ? 'Di awal jalur' : 'Setelah ${nav.posSebelum!.pos.nama}')
                  : null,
            ),
            if (jalurBuatanPengguna(jalur.id))
              // Jalur buatan sendiri: "GPX"-nya adalah jalur itu sendiri → perbarui / hapus jalurnya.
              _KartuSumber(
                jalur: jalur,
                labelImpor: 'Perbarui Jalur',
                onImpor: () async {
                  if (await perbaruiJalur(context, ref, gunung: gunung, jalurId: jalur.id)) {
                    _snack('${jalur.namaLengkap} diperbarui.');
                  }
                },
                labelHapus: 'Hapus Jalur',
                onHapus: () async {
                  if (await hapusJalurBuatan(context, ref, jalur)) {
                    setState(() => _dipilih = null);
                    _snack('${jalur.namaLengkap} dihapus.');
                  }
                },
              )
            else
              _KartuSumber(
                jalur: jalur,
                onImpor: () => _imporGpx(jalur),
                onHapus: ref.watch(jalurImporProvider).value?.any((g) => g.jalurId == jalur.id) == true
                    ? () => _hapusGpx(jalur)
                    : null,
              ),
            LabelSeksi(
              'Pos pendakian',
              aksi: Text('${jalur.pos.length} pos', style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
            ),
            GrupDaftar(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                  child: Column(
                    children: [
                      for (final (i, (_, _, e)) in urutan.indexed)
                        if (e is PosPendakian)
                          _BarisPos(
                            pos: e,
                            status: status(e),
                            sisaKm: e.nama == namaTarget && nav?.jarakKePosM != null ? nav!.jarakKePosM! / 1000 : null,
                            eta: e.nama == namaTarget ? nav?.etaKePos : null,
                            terakhir: i == urutan.length - 1,
                          )
                        else if (e is TitikDiJalur)
                          BarisTitikSaya(
                            item: e,
                            terakhir: i == urutan.length - 1,
                            dilewati: ditempuh && e.sepanjangM <= nav.sepanjangM,
                            onJadikanPos: jalurBuatanPengguna(jalur.id)
                                ? () async {
                                    await jadikanPosJalur(ref, jalur, e.titik);
                                    _snack('${e.titik.nama} kini menjadi pos ${jalur.namaLengkap}.');
                                  }
                                : null,
                          ),
                    ],
                  ),
                ),
              ],
            ),
            if (letak.diLuar.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              TitikDiLuarJalur(titik: letak.diLuar),
            ],
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: aktif?.jalur.id == jalur.id ? 'Buka Peta Navigasi' : 'Pakai Jalur Ini',
              onPressed: () {
                if (aktif?.jalur.id != jalur.id) {
                  ref
                      .read(rencanaProvider.notifier)
                      .atur(RencanaPendakian(gunungId: gunungId, naikId: jalur.id, turunId: jalur.id));
                }
                context.go(Routes.peta);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SoftButton(label: 'Bagikan GPX', icon: Symbols.ios_share, expand: true, onPressed: () => _eksporGpx(jalur)),
            const CatatanGrup('Data jalur tersimpan offline di perangkat.'),
          ],
        ),
      ),
    );
  }
}

class _KartuSumber extends StatelessWidget {
  const _KartuSumber({
    required this.jalur,
    required this.onImpor,
    this.onHapus,
    this.labelImpor,
    this.labelHapus = 'Hapus GPX',
  });

  final Jalur jalur;
  final VoidCallback onImpor;
  final VoidCallback? onHapus;
  final String? labelImpor;
  final String labelHapus;

  @override
  Widget build(BuildContext context) {
    final ok = jalur.terverifikasi;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: GrupDaftar(
        children: [
          BarisDaftar(
            awal: Icon(
              ok ? Symbols.verified : Symbols.info,
              color: ok ? AppColors.green : AppColors.orangeInk,
              size: 20,
            ),
            judul: ok ? 'Jalur terverifikasi' : 'Garis jalur masih perkiraan',
            isi: ok
                ? 'Sumber: ${jalur.sumber}. Peringatan keluar & salah jalur aktif.'
                : 'Peringatan keluar jalur nonaktif agar tidak ada alarm palsu. Impor GPX dari survei GPS, '
                      'ketua rombongan, atau aplikasi lain untuk mengaktifkannya.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
            child: Row(
              children: [
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.navy),
                  onPressed: onImpor,
                  child: Text(labelImpor ?? (ok ? 'Ganti GPX' : 'Impor GPX')),
                ),
                if (onHapus != null)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.red),
                    onPressed: onHapus,
                    child: Text(labelHapus),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RuteCard extends StatelessWidget {
  const _RuteCard({required this.jalur, required this.ditempuh, required this.progres, this.posisiTeks});

  final Jalur jalur;
  final bool ditempuh;
  final double progres;
  final String? posisiTeks;

  @override
  Widget build(BuildContext context) {
    return GrupDaftar(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${jalur.namaLengkap} (${jalur.kode})', style: AppTypography.bodyLg.w(600).c(AppColors.ink)),
              const SizedBox(height: 2),
              Text(
                ditempuh
                    ? 'Sedang ditempuh · ${posisiTeks ?? ''}'
                    : 'Basecamp ${jalur.basecamp.nama} · ${jalur.waktu} jam naik',
                style: AppTypography.bodyMd,
              ),
              if (ditempuh) ...[
                const SizedBox(height: AppSpacing.sm + 4),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: AppRadius.pill,
                        child: LinearProgressIndicator(value: progres, minHeight: 6),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 4),
                    Text('${(progres * 100).round()}%', style: AppTypography.bodyMd.w(600).c(AppColors.ink)),
                  ],
                ),
              ],
            ],
          ),
        ),
        DeretAngka(
          item: [
            ('Jarak', Fmt.desimal(jalur.jarakKm), 'km'),
            ('Naik', '+${Fmt.ribuan(jalur.elevasiNaik)}', 'm'),
            ('Sumber air', '${jalur.jumlahSumberAir}', 'titik'),
          ],
        ),
      ],
    );
  }
}

enum _Status { selesai, target, nanti }

/// Satu pos di garis waktu: titik kecil + garis tipis di kiri, teks di kanan (tanpa kartu).
class _BarisPos extends StatelessWidget {
  const _BarisPos({required this.pos, required this.status, required this.terakhir, this.sisaKm, this.eta});

  final PosPendakian pos;
  final _Status status;
  final bool terakhir;
  final double? sisaKm;
  final Duration? eta;

  @override
  Widget build(BuildContext context) {
    final target = status == _Status.target;
    final selesai = status == _Status.selesai;
    final puncak = pos.jenis == JenisPos.puncak;

    final warnaTitik = switch (status) {
      _Status.selesai => AppColors.green,
      _Status.target => AppColors.orange,
      _Status.nanti when puncak => AppColors.navy,
      _Status.nanti => AppColors.outlineVariant,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!terakhir)
                  Positioned(
                    top: 14,
                    bottom: 0,
                    child: Container(width: 2, color: selesai ? AppColors.green : AppColors.border),
                  ),
                Container(
                  width: target ? 14 : 12,
                  height: target ? 14 : 12,
                  margin: EdgeInsets.only(top: target ? 4 : 5),
                  decoration: BoxDecoration(
                    color: selesai || target || puncak ? warnaTitik : AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: warnaTitik, width: 2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md + 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          pos.nama,
                          style: AppTypography.bodyLg.w(target || puncak ? 600 : 500).c(AppColors.ink),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(Fmt.mdpl(pos.elevasi), style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
                    ],
                  ),
                  if (target)
                    Text(
                      [
                        'Berikutnya',
                        if (sisaKm != null) 'sisa ${Fmt.km(sisaKm!)}',
                        if (eta != null) formatEta(eta!),
                      ].join(' · '),
                      style: AppTypography.bodyMd.w(600).c(AppColors.orangeInk),
                    )
                  else if (selesai)
                    Text('Terlewati', style: AppTypography.bodyMd.w(500).c(AppColors.green))
                  else if (pos.subjudul != null)
                    Text(pos.subjudul!, style: AppTypography.bodyMd.w(500).c(AppColors.inkVariant)),
                  const SizedBox(height: 2),
                  Text(pos.deskripsi, style: AppTypography.bodyMd),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab Jalur untuk gunung yang belum punya jalur: jalur otomatis dari OSM, tambah sendiri, atau rekam.
class _JalurKosong extends ConsumerWidget {
  const _JalurKosong({required this.gunung, required this.onTersimpan});

  final Gunung gunung;
  final ValueChanged<String> onTersimpan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TarikSegarkan(
      onRefresh: () => segarkanData(ref, gunungId: gunung.id),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
        children: [
          Text(gunung.nama, style: AppTypography.headlineSm.c(AppColors.ink)),
          Text(Fmt.mdpl(gunung.ketinggian), style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Gunung ini belum punya jalur di aplikasi. Setelah jalur tersimpan, urutan pos, mata air, dan '
            'progres pendakian tampil di sini.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.md),
          SaranJalurOsm(gunung: gunung, onTersimpan: onTersimpan),
          if (ref.watch(titikGunungProvider(gunung.id)) case final titik when titik.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            DaftarTitikTanpaJalur(titik: titik),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'Tambah Jalur Sendiri',
            onPressed: () async {
              final id = await tambahJalurSendiri(context, ref, gunung);
              if (id != null) onTersimpan(id);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          SoftButton(label: 'Rekam Jalur di Lapangan', expand: true, onPressed: () => context.go(Routes.peta)),
        ],
      ),
    );
  }
}
