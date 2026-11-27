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
                const Icon(Symbols.route, size: 48, color: AppColors.navy),
                const SizedBox(height: 12),
                Text('Belum ada jalur dipilih', style: AppTypography.headlineSm, textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text(
                  'Pilih gunung lalu jalur yang akan kamu lalui. Urutan pos, mata air, dan progres '
                  'pendakian akan tampil di sini.',
                  style: AppTypography.bodyMd,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Pilih Gunung & Jalur',
                  leadingIcon: Symbols.landscape,
                  onPressed: () => context.go(Routes.pilihGunung),
                ),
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
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jalur', style: AppTypography.headlineMd),
                      Text('${gunung.nama} (${Fmt.mdpl(gunung.ketinggian)})', style: AppTypography.bodySm),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Pantau urutan pos, ketersediaan mata air, dan elevasi rute ekspedisi.', style: AppTypography.bodyMd),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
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
                    avatar: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: terpilih ? AppColors.white : AppColors.trail(j.kode),
                        shape: BoxShape.circle,
                      ),
                    ),
                    label: Text('Jalur ${j.kode} (${j.nama})'),
                    selectedColor: AppColors.trail(j.kode),
                    backgroundColor: AppColors.white,
                    side: BorderSide(color: terpilih ? Colors.transparent : AppColors.border),
                    labelStyle: AppTypography.labelMd.copyWith(
                      fontSize: 13,
                      letterSpacing: 0,
                      color: terpilih ? AppColors.white : AppColors.ink,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            _RuteCard(
              jalur: jalur,
              ditempuh: ditempuh,
              progres: ditempuh ? nav.persen : 0,
              posisiTeks: ditempuh
                  ? 'Posisi: ${nav.posSebelum == null ? 'awal jalur' : 'setelah ${nav.posSebelum!.pos.nama}'}'
                  : null,
            ),
            const SizedBox(height: 12),
            if (jalurBuatanPengguna(jalur.id))
              // Jalur buatan sendiri: "GPX"-nya adalah jalur itu sendiri → perbarui / hapus jalurnya.
              _KartuSumber(
                jalur: jalur,
                labelImpor: 'Perbarui Jalur',
                ikonImpor: Symbols.sync,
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
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const Icon(Symbols.timeline, color: AppColors.navy),
                const SizedBox(width: 8),
                Expanded(child: Text('Urutan Pos & Elevasi', style: AppTypography.headlineSm)),
                StatusChip(label: '${jalur.pos.length} Pos Perjalanan'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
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
            if (letak.diLuar.isNotEmpty) ...[
              TitikDiLuarJalur(titik: letak.diLuar),
              const SizedBox(height: AppSpacing.md),
            ],
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: aktif?.jalur.id == jalur.id ? 'Buka Peta Navigasi' : 'Pakai Jalur Ini',
              leadingIcon: Symbols.map,
              onPressed: () {
                if (aktif?.jalur.id != jalur.id) {
                  ref
                      .read(rencanaProvider.notifier)
                      .atur(RencanaPendakian(gunungId: gunungId, naikId: jalur.id, turunId: jalur.id));
                }
                context.go(Routes.peta);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Symbols.cloud_sync, size: 16, color: AppColors.inkVariant),
                const SizedBox(width: 4),
                Text('Data jalur tersimpan offline', style: AppTypography.bodySm),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _eksporGpx(jalur),
                  icon: const Icon(Symbols.share, size: 16, color: AppColors.orangeInk),
                  label: Text('Bagikan GPX', style: AppTypography.labelMd.c(AppColors.orangeInk)),
                ),
              ],
            ),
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
    this.ikonImpor = Symbols.upload_file,
    this.labelHapus = 'Hapus GPX',
  });

  final Jalur jalur;
  final VoidCallback onImpor;
  final VoidCallback? onHapus;
  final String? labelImpor;
  final IconData ikonImpor;
  final String labelHapus;

  @override
  Widget build(BuildContext context) {
    final ok = jalur.terverifikasi;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ok ? AppColors.greenSoft : AppColors.orangeSoft.withValues(alpha: 0.5),
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ok ? Symbols.verified : Symbols.info, color: ok ? AppColors.green : AppColors.orangeInk, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ok ? 'Jalur terverifikasi' : 'Garis jalur masih perkiraan',
                  style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ok
                ? 'Sumber: ${jalur.sumber}. Peringatan keluar & salah jalur aktif.'
                : 'Peringatan keluar jalur nonaktif agar tidak ada alarm palsu. Impor GPX dari survei GPS, '
                      'ketua rombongan, atau aplikasi lain untuk mengaktifkannya.',
            style: AppTypography.bodySm.c(AppColors.ink),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SoftButton(
                label: labelImpor ?? (ok ? 'Ganti GPX' : 'Impor GPX'),
                icon: ikonImpor,
                background: AppColors.white,
                onPressed: onImpor,
              ),
              if (onHapus != null)
                SoftButton(
                  label: labelHapus,
                  icon: Symbols.delete,
                  background: AppColors.white,
                  foreground: AppColors.red,
                  onPressed: onHapus,
                ),
            ],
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
    final warna = AppColors.trail(jalur.kode);
    Widget metrik(IconData ikon, String label, String nilai, String unit) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, size: 16, color: warna),
                const SizedBox(width: 4),
                Flexible(child: Text(label, style: AppTypography.bodySm)),
              ],
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: nilai, style: AppTypography.telemetryMd),
                  TextSpan(text: ' $unit', style: AppTypography.bodySm),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(ditempuh ? 'RUTE TERPILIH' : 'RUTE ALTERNATIF', style: AppTypography.labelSm)),
              if (ditempuh) const StatusChip(label: 'Sedang Ditempuh', tone: ChipTone.warning, icon: Symbols.hiking),
            ],
          ),
          const SizedBox(height: 4),
          Text('${jalur.namaLengkap} (${jalur.kode})', style: AppTypography.headlineSm.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          if (ditempuh) ...[
            Row(
              children: [
                const Icon(Symbols.warning, size: 16, color: AppColors.orange),
                const SizedBox(width: 6),
                Expanded(child: Text(posisiTeks ?? '', style: AppTypography.bodySm.c(AppColors.ink))),
                Text(
                  '${(progres * 100).round()}% Selesai',
                  style: AppTypography.labelMd.copyWith(color: AppColors.orangeInk, letterSpacing: 0),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(value: progres, minHeight: 8),
            ),
          ] else
            Text('Basecamp ${jalur.basecamp.nama} · ${jalur.waktu} jam naik', style: AppTypography.bodySm),
          const SizedBox(height: 12),
          Row(
            children: [
              metrik(Symbols.straighten, 'Jarak', Fmt.desimal(jalur.jarakKm), 'km'),
              const SizedBox(width: 8),
              metrik(Symbols.trending_up, 'Elevasi', '+${Fmt.ribuan(jalur.elevasiNaik)}', 'm'),
              const SizedBox(width: 8),
              metrik(Symbols.water_drop, 'Sumber Air', '${jalur.jumlahSumberAir}', 'titik'),
            ],
          ),
        ],
      ),
    );
  }
}

enum _Status { selesai, target, nanti }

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
    final temu = pos.jenis == JenisPos.titikTemu || pos.jenis == JenisPos.persimpangan;

    final (ikon, bg, fg) = switch (status) {
      _Status.selesai => (Symbols.check, AppColors.green, AppColors.white),
      _Status.target => (Symbols.my_location, AppColors.orange, AppColors.white),
      _Status.nanti when puncak => (Symbols.flag, AppColors.navy, AppColors.white),
      _Status.nanti when temu => (Symbols.call_merge, AppColors.navy, AppColors.white),
      _Status.nanti when pos.jenis == JenisPos.sumberAir => (Symbols.water_drop, AppColors.surfaceHigh, AppColors.navy),
      _Status.nanti => (Symbols.landscape, AppColors.surfaceHigh, AppColors.navy),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!terakhir)
                  Positioned(
                    top: 22,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      color: selesai ? AppColors.green.withValues(alpha: 0.5) : AppColors.border,
                    ),
                  ),
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 3),
                    boxShadow: target
                        ? [BoxShadow(color: AppColors.orange.withValues(alpha: 0.3), blurRadius: 0, spreadRadius: 5)]
                        : null,
                  ),
                  child: Icon(ikon, color: fg, size: 20, weight: 700),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: target ? AppColors.orange.withValues(alpha: 0.5) : AppColors.border),
                  boxShadow: target ? AppColors.softShadow : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (target) ...[
                      const StatusChip(label: 'TARGET BERIKUTNYA', tone: ChipTone.warning, icon: Symbols.near_me),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(pos.nama, style: AppTypography.titleMd.copyWith(fontSize: target ? 19 : 16)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: puncak
                                ? AppColors.navy
                                : target
                                ? AppColors.orangeSoft
                                : AppColors.surfaceHigh,
                            borderRadius: AppRadius.pill,
                          ),
                          child: Text(
                            Fmt.mdpl(pos.elevasi),
                            style: AppTypography.labelMd.copyWith(
                              fontSize: 12,
                              letterSpacing: 0,
                              color: puncak ? AppColors.white : AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (selesai) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Symbols.done_all, size: 16, color: AppColors.green),
                          const SizedBox(width: 4),
                          Text(
                            'Terlewati',
                            style: AppTypography.labelMd.copyWith(color: AppColors.green, letterSpacing: 0),
                          ),
                        ],
                      ),
                    ] else if (pos.subjudul != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        pos.subjudul!,
                        style: AppTypography.labelMd.copyWith(
                          letterSpacing: 0,
                          color: puncak ? AppColors.red : AppColors.orangeInk,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(pos.deskripsi, style: AppTypography.bodyMd),
                    if (target) ...[
                      const Divider(height: 20),
                      Row(
                        children: [
                          const Icon(Symbols.straighten, size: 16, color: AppColors.red),
                          const SizedBox(width: 4),
                          Text(
                            sisaKm == null ? '-' : 'Sisa ${Fmt.km(sisaKm!)}',
                            style: AppTypography.bodySm.c(AppColors.ink),
                          ),
                          const SizedBox(width: 14),
                          const Icon(Symbols.schedule, size: 16, color: AppColors.orange),
                          const SizedBox(width: 4),
                          Text(
                            eta == null ? '-' : 'Est. ${formatEta(eta!)}',
                            style: AppTypography.bodySm.c(AppColors.ink),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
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
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
        children: [
          Text('Jalur', style: AppTypography.headlineMd),
          Text('${gunung.nama} (${Fmt.mdpl(gunung.ketinggian)})', style: AppTypography.bodySm),
          const SizedBox(height: 10),
          Text(
            'Gunung ini belum punya jalur di aplikasi. Pilih salah satu cara di bawah — setelah tersimpan, '
            'urutan pos, mata air, dan progres pendakian tampil di sini.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.md),
          SaranJalurOsm(gunung: gunung, onTersimpan: onTersimpan),
          if (ref.watch(titikGunungProvider(gunung.id)) case final titik when titik.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            DaftarTitikTanpaJalur(titik: titik),
          ],
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Tambah Jalur Sendiri',
            leadingIcon: Symbols.add_road,
            onPressed: () async {
              final id = await tambahJalurSendiri(context, ref, gunung);
              if (id != null) onTersimpan(id);
            },
          ),
          const SizedBox(height: 10),
          OutlineRowButton(
            label: 'Rekam Jalur di Lapangan',
            icon: Symbols.footprint,
            onPressed: () => context.go(Routes.peta),
          ),
        ],
      ),
    );
  }
}
