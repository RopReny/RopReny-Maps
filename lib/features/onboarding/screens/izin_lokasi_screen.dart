import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/sensors/sensor_services.dart';
import '../../navigasi/sensor_providers.dart';
import '../onboarding_state.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_parts.dart';

/// Layar 03 — Izin Lokasi & Baterai.
///
/// Permintaan izin sungguhan (geolocator) dipasang di tahap fitur GPS;
/// untuk sekarang tombol hanya menandai onboarding selesai.
class IzinLokasiScreen extends ConsumerStatefulWidget {
  const IzinLokasiScreen({super.key});

  @override
  ConsumerState<IzinLokasiScreen> createState() => _IzinLokasiScreenState();
}

class _IzinLokasiScreenState extends ConsumerState<IzinLokasiScreen> {
  bool _menghubungkan = false;

  Future<void> _selesai({required bool izinkan}) async {
    if (izinkan) {
      setState(() => _menghubungkan = true);
      final status = await ref.read(izinLokasiProvider.notifier).minta();
      if (!mounted) return;
      if (status != StatusIzinLokasi.diizinkan) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == StatusIzinLokasi.layananMati
                  ? 'GPS ponsel mati. Aktifkan Lokasi nanti sebelum mendaki.'
                  : 'Izin lokasi belum diberikan. Kamu bisa mengizinkannya nanti dari layar Peta.',
            ),
          ),
        );
      }
    }
    await ref.read(onboardingSelesaiProvider.notifier).selesai();
    if (mounted) context.go(Routes.pilihGunung);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, AppSpacing.page, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: () => context.canPop() ? context.pop() : context.go(Routes.onboarding2),
                    icon: const Icon(Symbols.arrow_back, color: AppColors.ink),
                  ),
                  const SizedBox(width: 4),
                  const StepPill(langkah: 3),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const GnssIllustration(),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Izinkan akses lokasi',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineLg.copyWith(fontSize: 28, color: AppColors.ink),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Dibutuhkan agar aplikasi tahu posisimu dan bisa memperingatkan saat kamu keluar jalur.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLg.copyWith(height: 1.55),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const GrupDaftar(
                      children: [
                        BarisDaftar(
                          awal: Icon(Symbols.my_location, color: AppColors.navy, size: 22),
                          judul: 'Lokasi presisi',
                          isi: 'Posisi di lereng gunung dihitung dari satelit, tanpa internet.',
                        ),
                        BarisDaftar(
                          awal: Icon(Symbols.battery_saver, color: AppColors.navy, size: 22),
                          judul: 'Tetap merekam di saku',
                          isi: 'Jejak terus tercatat saat layar mati atau ponsel di dalam ransel.',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Data lokasi hanya disimpan di perangkatmu.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm.c(AppColors.telemetryGray),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const PageDots(aktif: 2),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, AppSpacing.sm),
              child: Column(
                children: [
                  PrimaryButton(
                    label: _menghubungkan ? 'Meminta izin…' : 'Izinkan Lokasi',
                    onPressed: _menghubungkan ? null : () => _selesai(izinkan: true),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _menghubungkan ? null : () => _selesai(izinkan: false),
                    style: TextButton.styleFrom(minimumSize: const Size.fromHeight(AppSpacing.touch)),
                    child: const Text('Nanti saja'),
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
