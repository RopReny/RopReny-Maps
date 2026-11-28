import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Komponen "daftar berkelompok" — bahasa visual utama aplikasi:
/// label seksi kecil → grup putih bergaris tipis (baris dipisah garis menjorok) → catatan kaki.

/// Label seksi kecil di atas grup/konten. [aksi] opsional di kanan (mis. "Lihat semua").
class LabelSeksi extends StatelessWidget {
  const LabelSeksi(this.teks, {super.key, this.aksi, this.atas = AppSpacing.lg});

  final String teks;
  final Widget? aksi;

  /// Jarak dari konten sebelumnya.
  final double atas;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpacing.xs, atas, aksi == null ? AppSpacing.xs : 0, AppSpacing.sm),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(teks, style: AppTypography.bodyMd.w(600).c(AppColors.telemetryGray)),
          ),
        ),
        ?aksi,
      ],
    ),
  );
}

/// Judul seksi yang lebih besar (untuk layar konten, mis. "Pos pendakian").
class JudulSeksi extends StatelessWidget {
  const JudulSeksi(this.teks, {super.key, this.keterangan, this.aksi, this.atas = AppSpacing.lg});

  final String teks;
  final String? keterangan;
  final Widget? aksi;
  final double atas;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: atas, bottom: AppSpacing.sm + 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(teks, style: AppTypography.headlineSm.c(AppColors.ink)),
              ),
              if (keterangan != null) ...[
                const SizedBox(height: 2),
                Text(keterangan!, style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
              ],
            ],
          ),
        ),
        ?aksi,
      ],
    ),
  );
}

/// Catatan kaki kecil di bawah grup.
class CatatanGrup extends StatelessWidget {
  const CatatanGrup(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.sm, AppSpacing.xs, 0),
    child: Text(teks, style: AppTypography.bodySm.copyWith(height: 1.45)),
  );
}

/// Wadah putih bergaris tipis; anak-anaknya dipisah garis tipis yang menjorok.
class GrupDaftar extends StatelessWidget {
  const GrupDaftar({super.key, required this.children, this.pemisah = true});

  final List<Widget> children;

  /// false = tanpa garis antar-anak (mis. isi grup berupa satu blok bebas).
  final bool pemisah;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: AppColors.border),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg - 1),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0 && pemisah) const Divider(height: 1, indent: AppSpacing.md),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Baris dasar: [awal] opsional, judul (+ keterangan) di kiri, [akhir] opsional di kanan.
class BarisDaftar extends StatelessWidget {
  const BarisDaftar({
    super.key,
    required this.judul,
    this.isi,
    this.awal,
    this.akhir,
    this.onTap,
    this.warnaJudul = AppColors.ink,
    this.panah = false,
  });

  final String judul;
  final String? isi;
  final Widget? awal;
  final Widget? akhir;
  final VoidCallback? onTap;
  final Color warnaJudul;

  /// Tampilkan chevron di kanan (baris yang membuka layar lain).
  final bool panah;

  @override
  Widget build(BuildContext context) {
    final kanan =
        akhir ?? (panah ? const Icon(Symbols.chevron_right, color: AppColors.outline, size: 22) : null);
    final konten = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.touch),
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.md, 10, kanan == null ? AppSpacing.md : AppSpacing.sm, 10),
        child: Row(
          children: [
            if (awal != null) ...[awal!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: AppTypography.bodyLg.w(500).c(warnaJudul)),
                  if (isi != null) ...[
                    const SizedBox(height: 2),
                    Text(isi!, style: AppTypography.bodyMd),
                  ],
                ],
              ),
            ),
            if (kanan != null) ...[const SizedBox(width: AppSpacing.sm), kanan],
          ],
        ),
      ),
    );
    if (onTap == null) return konten;
    return InkWell(onTap: onTap, child: konten);
  }
}

/// Baris berisi label di kiri dan nilai di kanan (mis. "Jarak · 12,4 km").
class BarisNilai extends StatelessWidget {
  const BarisNilai({super.key, required this.label, required this.nilai, this.warnaNilai = AppColors.ink});

  final String label;
  final String nilai;
  final Color warnaNilai;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodyLg.c(AppColors.inkVariant)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: AppTypography.bodyLg.w(600).c(warnaNilai).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Deretan angka ringkas (2–4 kolom) tanpa kotak per angka: label kecil di atas, angka di bawah.
class DeretAngka extends StatelessWidget {
  const DeretAngka({super.key, required this.item, this.padding = const EdgeInsets.all(AppSpacing.md)});

  /// (label, nilai, satuan?)
  final List<(String, String, String?)> item;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (label, nilai, satuan)) in item.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.bodySm.c(AppColors.telemetryGray), maxLines: 1),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: nilai, style: AppTypography.telemetryMd),
                        if (satuan != null)
                          TextSpan(text: ' $satuan', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
