import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../../profil/pengaturan_state.dart';
import '../widgets/compass_dial.dart';
import '../../../core/geo/koordinat.dart';

/// Layar 13 — Kompas & Altimeter dari magnetometer, GPS, dan barometer ponsel.
class KompasScreen extends ConsumerStatefulWidget {
  const KompasScreen({super.key});

  @override
  ConsumerState<KompasScreen> createState() => _KompasScreenState();
}

class _KompasScreenState extends ConsumerState<KompasScreen> {
  /// Azimut yang dikunci pengguna (ikuti arah ini tanpa tujuan pos).
  double? _terkunci;

  void _kalibrasi() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Symbols.rotate_right, size: 48, color: AppColors.orange),
              const SizedBox(height: 12),
              Text('Kalibrasi Kompas', style: AppTypography.headlineSm),
              const SizedBox(height: 8),
              Text(
                'Gerakkan ponsel membentuk angka delapan di udara beberapa kali. Jauhkan dari logam, magnet, '
                'dan perangkat elektronik lain.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyLg,
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(label: 'Selesai', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kompas = ref.watch(arahProvider);
    final posisi = ref.watch(posisiProvider).value;
    final nav = ref.watch(navigasiProvider);
    final tinggi = ref.watch(ketinggianProvider);
    final tekanan = ref.watch(tekananProvider).value;
    final format = ref.watch(pengaturanProvider.select((p) => p.format));

    final adaMagnet = kompas.value != null;
    final arah = kompas.value ?? posisi?.arahGerak ?? 0;
    final target = _terkunci ?? nav?.bearingKePos;
    final labelTarget = _terkunci != null
        ? 'KUNCI'
        : nav?.posBerikut?.pos.nama.split(' ').take(2).join(' ').toUpperCase();
    final selisih = target == null ? null : ((target - arah + 540) % 360) - 180;

    return Scaffold(
      appBar: const BackTitleAppBar(title: 'Kompas Altimeter'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: adaMagnet ? AppColors.green.withValues(alpha: 0.2) : AppColors.orangeSoft,
                        borderRadius: AppRadius.pill,
                      ),
                      child: Text(
                        adaMagnet ? 'MAGNETOMETER AKTIF' : 'TANPA MAGNETOMETER',
                        style: AppTypography.labelMd.c(AppColors.ink),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      adaMagnet ? 'Utara magnetik' : 'Memakai arah gerak GPS (berjalanlah)',
                      textAlign: TextAlign.end,
                      style: AppTypography.bodySm.w(500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (target != null)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.orangeSoft.withValues(alpha: 0.75),
                  borderRadius: AppRadius.pill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.rotate(
                      angle: (selisih ?? 0) * math.pi / 180,
                      child: const Icon(Symbols.navigation, color: AppColors.orangeInk, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _terkunci != null
                            ? 'Azimut terkunci ${_terkunci!.round()}° ${arahMataAngin(_terkunci!, singkat: true)}'
                            : 'Target: ${nav!.posBerikut!.pos.nama} (${target.round()}° • '
                                  '${Fmt.km(nav.jarakKePosM! / 1000)})',
                        textAlign: TextAlign.center,
                        style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, c) {
              final ukuran = Size.square(math.min(c.maxWidth, 360));
              return Center(
                child: Semantics(
                  label: 'Kompas. Arah ${arah.round()} derajat ${arahMataAngin(arah)}.',
                  child: SizedBox.fromSize(
                    size: ukuran,
                    child: CompassDial(heading: arah, target: target, targetLabel: labelTarget),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${arah.round()}°', style: AppTypography.displayLg.copyWith(fontSize: 44)),
                  TextSpan(
                    text: '  ${arahMataAngin(arah).toUpperCase()} (${arahMataAngin(arah, singkat: true)})',
                    style: AppTypography.headlineSm.copyWith(color: AppColors.orange, fontSize: 20),
                  ),
                ],
              ),
            ),
          ),
          if (selisih != null) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(
                selisih.abs() < 8
                    ? 'Tepat di arah tujuan'
                    : 'Putar ${selisih > 0 ? 'ke kanan' : 'ke kiri'} ${selisih.abs().round()}°',
                style: AppTypography.labelMd.copyWith(
                  color: selisih.abs() < 8 ? AppColors.green : AppColors.inkVariant,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _terkunci = _terkunci == null ? arah : null);
                    },
                    icon: Icon(_terkunci != null ? Symbols.lock : Symbols.lock_open),
                    label: Text(_terkunci != null ? 'Buka Kunci' : 'Kunci Azimut'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: SoftButton(label: 'Kalibrasi (Gaya 8)', icon: Symbols.sync, onPressed: _kalibrasi),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TwoColumnGrid(
            children: [
              MetricTile(
                large: true,
                icon: Symbols.altitude,
                label: 'Elevasi',
                value: tinggi.meter == null ? '--' : Fmt.ribuan(tinggi.meter!.round()),
                unit: 'mdpl',
                caption: 'Sumber: ${tinggi.sumber}',
                color: AppColors.card,
              ),
              MetricTile(
                large: true,
                icon: Symbols.compress,
                label: 'Tekanan Udara',
                value: tekanan == null ? '--' : tekanan.toStringAsFixed(0),
                unit: 'hPa',
                caption: tekanan == null ? 'Ponsel tanpa barometer' : 'Turun cepat = cuaca memburuk',
                captionColor: tekanan == null ? null : AppColors.orangeInk,
                color: AppColors.card,
              ),
              _KoordinatTile(teks: posisi == null ? '--' : formatKoordinat(posisi.titik, format), format: format.label),
              MetricTile(
                large: true,
                icon: Symbols.my_location,
                label: 'Akurasi GPS',
                value: posisi == null ? '--' : '±${posisi.akurasi.round()}',
                unit: 'm',
                caption: posisi == null
                    ? 'Mencari satelit…'
                    : (posisi.akurasi <= 10 ? 'Presisi tinggi' : 'Presisi sedang'),
                color: AppColors.card,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KoordinatTile extends StatelessWidget {
  const _KoordinatTile({required this.teks, required this.format});

  final String teks;
  final String format;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('KOORDINAT', style: AppTypography.labelSm)),
            const Icon(Symbols.location_on, size: 18, color: AppColors.navy),
          ],
        ),
        const SizedBox(height: 6),
        Text(teks, style: AppTypography.telemetrySm.copyWith(fontSize: 15, color: AppColors.ink)),
        const SizedBox(height: 4),
        Text('Format $format (WGS84)', style: AppTypography.bodySm),
      ],
    ),
  );
}
