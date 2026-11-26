import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/models/jalur.dart';
import '../../kompas/widgets/compass_dial.dart';
import '../peta_state.dart';

// Kartu-kartu layar peringatan navigasi (layar 12).
/// Nilai yang ditampilkan di layar 12: dari mesin navigasi, atau contoh saat simulasi.
class DataPeringatan {
  const DataPeringatan({
    required this.jenis,
    required this.deviasiM,
    required this.arahKembali,
    required this.rencana,
    required this.jalurLain,
    required this.titikCabang,
    this.jarakCabangM,
    this.sisaKm,
    this.posBerikut,
    this.jarakPosKm,
    this.eta,
    this.simulasi = false,
  });

  final JenisPeringatan jenis;
  final double deviasiM;
  final double arahKembali;
  final Jalur? rencana;
  final Jalur? jalurLain;
  final String titikCabang;
  final double? jarakCabangM;
  final double? sisaKm;
  final String? posBerikut;
  final double? jarakPosKm;
  final Duration? eta;
  final bool simulasi;
}

class KartuPeringatanMerah extends StatelessWidget {
  const KartuPeringatanMerah({super.key, required this.data});

  final DataPeringatan data;

  @override
  Widget build(BuildContext context) {
    final salah = data.jenis == JenisPeringatan.salahJalur && data.jalurLain != null;
    final deviasi = data.deviasiM.round();
    final arah = data.arahKembali;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: AppColors.red, borderRadius: AppRadius.card, boxShadow: AppColors.softShadow),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Symbols.warning, color: AppColors.white, size: 28),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.2),
                    borderRadius: AppRadius.pill,
                  ),
                  child: Text(
                    salah ? 'OFF-ROUTE / SALAH JALUR' : 'KELUAR JALUR',
                    style: AppTypography.labelMd.c(AppColors.white),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: const BoxDecoration(color: AppColors.white, borderRadius: AppRadius.pill),
                  child: Text(data.simulasi ? 'SIMULASI' : 'GPS LIVE', style: AppTypography.labelSm.c(AppColors.ink)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              salah
                  ? 'Kamu Masuk ${data.jalurLain!.namaLengkap} (${data.jalurLain!.kode})'
                  : 'Kamu Keluar dari ${data.rencana?.namaLengkap ?? 'Jalur'}',
              style: AppTypography.headlineMd.c(AppColors.white),
            ),
            const SizedBox(height: 4),
            Text(
              salah
                  ? 'Bukan rute terencana (${data.rencana?.kode} · ${data.rencana?.nama}). '
                        'Kamu telah menjauh $deviasi meter dari jalur rencana.'
                  : 'Posisimu $deviasi meter dari jalur terdekat. Berhenti dan kembali ke jalur sebelum melanjutkan.',
              style: AppTypography.bodyMd.c(AppColors.white.withValues(alpha: 0.92)),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _KotakGelap(
                      label: 'Deviasi Rute',
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$deviasi', style: AppTypography.telemetryLg.c(AppColors.white)),
                            TextSpan(text: ' meter', style: AppTypography.bodySm.c(AppColors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KotakGelap(
                      label: 'Arah Kembali',
                      child: Row(
                        children: [
                          Transform.rotate(
                            angle: arah * math.pi / 180,
                            child: const Icon(Symbols.navigation, color: AppColors.white, size: 22),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${arah.round()}° ${arahMataAngin(arah, singkat: true)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd.c(AppColors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KotakGelap extends StatelessWidget {
  const _KotakGelap({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(AppRadius.base),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label.toUpperCase(), style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.85))),
        const SizedBox(height: 4),
        child,
      ],
    ),
  );
}

class KartuPercabangan extends StatelessWidget {
  const KartuPercabangan({super.key, required this.data});

  final DataPeringatan data;

  @override
  Widget build(BuildContext context) {
    final dekat = data.jenis == JenisPeringatan.percabangan;
    final rencana = data.rencana;
    final lain = data.jalurLain;
    final jarak = data.jarakCabangM;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.orange, borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Symbols.alt_route, color: AppColors.ink, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dekat
                        ? 'PERINGATAN PERCABANGAN • ${data.titikCabang.toUpperCase()}'
                              '${jarak == null ? '' : ' DALAM ${jarak.round()} M'}'
                        : 'PERINGATAN PERCABANGAN • TITIK PISAH ${data.titikCabang.toUpperCase()}',
                    style: AppTypography.labelMd.copyWith(color: AppColors.ink, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DIAGRAM SKEMA PERCABANGAN', style: AppTypography.labelSm.c(AppColors.ink)),
                const SizedBox(height: 8),
                Container(
                  height: 130,
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.base)),
                  child: CustomPaint(
                    painter: _DiagramPercabangan(
                      salah: !dekat,
                      kodeA: rencana?.kode ?? 'A',
                      namaA: rencana?.nama ?? 'Rencana',
                      kodeB: lain?.kode ?? 'B',
                      namaB: lain?.nama ?? 'Lain',
                      titik: data.titikCabang,
                    ),
                    size: Size.infinite,
                  ),
                ),
                const SizedBox(height: 10),
                if (rencana != null)
                  _OpsiCabang(
                    kode: rencana.kode,
                    judul: 'Ikuti: ${rencana.namaLengkap}',
                    isi: 'Menuju ${rencana.basecamp.nama}. Sesuai rencana pendakianmu.',
                    chip: const StatusChip(label: 'Rencana Kamu', tone: ChipTone.success),
                  ),
                if (lain != null) ...[
                  const SizedBox(height: 8),
                  _OpsiCabang(
                    kode: lain.kode,
                    judul: 'Hindari: ${lain.namaLengkap}',
                    isi: 'Menuju ${lain.basecamp.alamat}. Basecamp berbeda — pastikan ada penjemputan.',
                    chip: const StatusChip(label: 'Beda Lembah', tone: ChipTone.danger),
                    abu: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpsiCabang extends StatelessWidget {
  const _OpsiCabang({required this.kode, required this.judul, required this.isi, required this.chip, this.abu = false});

  final String kode;
  final String judul;
  final String isi;
  final Widget chip;
  final bool abu;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: abu ? AppColors.surfaceHigh : AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.base),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.trail(kode), shape: BoxShape.circle),
          child: Text(kode, style: AppTypography.labelMd.c(AppColors.white)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(judul, style: AppTypography.titleMd)),
                  chip,
                ],
              ),
              const SizedBox(height: 2),
              Text(isi, style: AppTypography.bodyMd),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Diagram skema: titik percabangan dengan jalur rencana (kiri) dan jalur lain (kanan).
class _DiagramPercabangan extends CustomPainter {
  _DiagramPercabangan({
    required this.salah,
    required this.kodeA,
    required this.namaA,
    required this.kodeB,
    required this.namaB,
    required this.titik,
  });

  final bool salah;
  final String kodeA, namaA, kodeB, namaB, titik;

  @override
  void paint(Canvas canvas, Size s) {
    final simpang = Offset(s.width * 0.5, s.height * 0.58);
    Paint garis(Color c, [double w = 4]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(simpang, Offset(simpang.dx, s.height * 0.92), garis(AppColors.telemetryGray));
    final a = Path()
      ..moveTo(simpang.dx, simpang.dy)
      ..quadraticBezierTo(s.width * 0.38, s.height * 0.22, s.width * 0.12, s.height * 0.2);
    canvas.drawPath(a, garis(AppColors.trail(kodeA)));
    final b = Path()
      ..moveTo(simpang.dx, simpang.dy)
      ..quadraticBezierTo(s.width * 0.62, s.height * 0.32, s.width * 0.9, s.height * 0.2);
    canvas.drawPath(b, garis(AppColors.trail(kodeB)));

    canvas.drawCircle(simpang, 7, Paint()..color = AppColors.orange);
    canvas.drawCircle(simpang, 7, garis(AppColors.white, 2));

    final posisi = salah ? Offset(s.width * 0.78, s.height * 0.24) : Offset(simpang.dx, s.height * 0.8);
    if (salah) {
      final jejak = Path()
        ..moveTo(simpang.dx, simpang.dy)
        ..lineTo(posisi.dx, posisi.dy);
      for (final m in jejak.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 8) {
          canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), garis(AppColors.red, 2));
        }
      }
    }
    canvas.drawCircle(posisi, 8, Paint()..color = AppColors.red.withValues(alpha: 0.25));
    canvas.drawCircle(posisi, 5, Paint()..color = AppColors.red);

    void teks(String t, Offset o, Color c) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: AppTypography.labelMd.copyWith(fontSize: 12, color: c, letterSpacing: 0),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: s.width * 0.4);
      tp.paint(canvas, o);
    }

    teks('Jalur $kodeA ($namaA)', Offset(s.width * 0.04, s.height * 0.04), AppColors.trail(kodeA));
    teks('Jalur $kodeB ($namaB)', Offset(s.width * 0.58, s.height * 0.04), AppColors.trail(kodeB));
    teks(titik, Offset(s.width * 0.1, simpang.dy - 4), AppColors.red);
    teks('Posisimu', Offset(posisi.dx + 10, posisi.dy + 4), AppColors.ink);
  }

  @override
  bool shouldRepaint(covariant _DiagramPercabangan old) =>
      old.salah != salah || old.kodeA != kodeA || old.kodeB != kodeB || old.titik != titik;
}

class TombolPeringatanBesar extends StatelessWidget {
  const TombolPeringatanBesar({
    super.key,
    required this.warna,
    required this.ikon,
    required this.teks,
    required this.onTap,
    this.warnaTeks = AppColors.white,
  });

  final Color warna;
  final Color warnaTeks;
  final IconData ikon;
  final String teks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: warna,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(ikon, color: warnaTeks, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  teks,
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineSm.copyWith(color: warnaTeks, fontSize: 17),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    ),
  );
}

class KartuStatusPeringatan extends StatelessWidget {
  const KartuStatusPeringatan({super.key, required this.data, required this.onSos});

  final DataPeringatan data;
  final VoidCallback onSos;

  @override
  Widget build(BuildContext context) {
    Widget kotak(String label, String nilai, String ket, {Color warna = AppColors.ink}) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.base)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: AppTypography.labelSm),
            const SizedBox(height: 4),
            FittedBox(child: Text(nilai, style: AppTypography.telemetryMd.c(warna))),
            Text(ket, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.bodySm),
          ],
        ),
      ),
    );
    final eta = data.eta;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                kotak('Sisa Jalur', data.sisaKm == null ? '--' : Fmt.km(data.sisaKm!), 'Sampai ujung jalur'),
                const SizedBox(width: 6),
                kotak(
                  'Waktu ke Pos',
                  eta == null ? '--' : formatEta(eta),
                  data.posBerikut ?? '-',
                  warna: AppColors.red,
                ),
                const SizedBox(width: 6),
                kotak('Pos Berikut', data.jarakPosKm == null ? '--' : Fmt.km(data.jarakPosKm!), data.posBerikut ?? '-'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Symbols.info, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ragu? Berhenti, buka Kompas, dan ikuti arah kembali ke jalur.',
                  style: AppTypography.bodySm.c(AppColors.ink),
                ),
              ),
              Material(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: onSos,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSpacing.touch),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Icon(Symbols.sos, color: AppColors.white),
                          const SizedBox(width: 8),
                          Text('SOS', style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
