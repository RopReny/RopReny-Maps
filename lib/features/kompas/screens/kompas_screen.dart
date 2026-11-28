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
import '../../../core/widgets/daftar_grup.dart';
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
    final labelTarget = _terkunci != null ? 'Kunci' : nav?.posBerikut?.pos.nama.split(' ').take(2).join(' ');
    final selisih = target == null ? null : ((target - arah + 540) % 360) - 180;

    return Scaffold(
      appBar: const BackTitleAppBar(title: 'Kompas'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xl),
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: adaMagnet ? AppColors.green : AppColors.orangeInk,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  adaMagnet ? 'Magnetometer aktif · utara magnetik' : 'Tanpa magnetometer · arah dari gerak GPS',
                  style: AppTypography.bodyMd.w(500).c(AppColors.inkVariant),
                ),
              ),
            ],
          ),
          if (target != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Transform.rotate(
                  angle: (selisih ?? 0) * math.pi / 180,
                  child: const Icon(Symbols.navigation, color: AppColors.orangeInk, size: 18),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _terkunci != null
                        ? 'Azimut terkunci ${_terkunci!.round()}° ${arahMataAngin(_terkunci!, singkat: true)}'
                        : 'Target: ${nav!.posBerikut!.pos.nama} · ${target.round()}° · '
                              '${Fmt.km(nav.jarakKePosM! / 1000)}',
                    style: AppTypography.bodyMd.w(500).c(AppColors.ink),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, c) {
              final ukuran = Size.square(math.min(c.maxWidth, 340));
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
            child: Text(
              '${arah.round()}°',
              style: AppTypography.displayLg.copyWith(fontSize: 48, color: AppColors.ink),
            ),
          ),
          Center(
            child: Text(
              '${arahMataAngin(arah)} (${arahMataAngin(arah, singkat: true)})',
              style: AppTypography.bodyLg.w(500).c(AppColors.inkVariant),
            ),
          ),
          if (selisih != null)
            Center(
              child: Text(
                selisih.abs() < 8
                    ? 'Tepat di arah tujuan'
                    : 'Putar ${selisih > 0 ? 'ke kanan' : 'ke kiri'} ${selisih.abs().round()}°',
                style: AppTypography.bodyMd.w(600).c(selisih.abs() < 8 ? AppColors.green : AppColors.orangeInk),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: AppSpacing.touch,
                  child: FilledButton(
                    style: FilledButton.styleFrom(textStyle: AppTypography.bodyMd.w(600)),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _terkunci = _terkunci == null ? arah : null);
                    },
                    child: Text(_terkunci != null ? 'Buka Kunci' : 'Kunci Azimut'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SoftButton(label: 'Kalibrasi (Gaya 8)', expand: true, onPressed: _kalibrasi),
              ),
            ],
          ),
          const LabelSeksi('Sensor'),
          GrupDaftar(
            children: [
              DeretAngka(
                item: [
                  ('Elevasi', tinggi.meter == null ? '--' : Fmt.ribuan(tinggi.meter!.round()), 'mdpl'),
                  ('Tekanan udara', tekanan == null ? '--' : tekanan.toStringAsFixed(0), 'hPa'),
                  ('Akurasi GPS', posisi == null ? '--' : '±${posisi.akurasi.round()}', 'm'),
                ],
              ),
              BarisNilai(
                label: 'Koordinat (${format.label})',
                nilai: posisi == null ? '--' : formatKoordinat(posisi.titik, format),
              ),
            ],
          ),
          CatatanGrup(
            [
              'Sumber ketinggian: ${tinggi.sumber}.',
              if (tekanan != null) 'Tekanan yang turun cepat menandakan cuaca memburuk.' else 'Ponsel tanpa barometer.',
            ].join(' '),
          ),
        ],
      ),
    );
  }
}
