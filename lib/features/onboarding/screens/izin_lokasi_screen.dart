import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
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
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 0),
              child: SizedBox(
                height: AppSpacing.touch,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          onTap: () => context.canPop() ? context.pop() : context.go(Routes.onboarding2),
                          child: const SizedBox(
                            width: AppSpacing.touch,
                            height: AppSpacing.touch,
                            child: Icon(Symbols.arrow_back, color: AppColors.heading, semanticLabel: 'Kembali'),
                          ),
                        ),
                      ),
                    ),
                    const StepPill(langkah: 3, icon: Symbols.security),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.md),
                child: Column(
                  children: [
                    const GnssIllustration(),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Izinkan Lokasi & Baterai',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineLg.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'GPS akurat mendeteksi deviasi jika kamu keluar dari jalur utama serta menghemat baterai saat layar padam.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLg.copyWith(height: 1.55),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const _IzinCard(
                      icon: Symbols.my_location,
                      iconBg: AppColors.navy,
                      judul: 'Izin Lokasi Presisi',
                      isi:
                          'Mendeteksi posisi koordinat lintang & bujur di lereng gunung secara realtime tanpa koneksi internet.',
                    ),
                    const SizedBox(height: 12),
                    const _IzinCard(
                      icon: Symbols.battery_saver,
                      iconBg: AppColors.orange,
                      judul: 'Optimalisasi Daya Latar',
                      isi:
                          'Perekaman jejak lintasan berjalan stabil saat ponsel di dalam ransel tanpa menguras daya baterai darurat.',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Symbols.verified_user, size: 18, color: AppColors.green),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Data GPS tersimpan offline di perangkat Anda',
                            style: AppTypography.labelMd.copyWith(color: AppColors.inkVariant),
                          ),
                        ),
                      ],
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
                    label: _menghubungkan ? 'Menghubungkan GNSS...' : 'Izinkan Lokasi',
                    leadingIcon: _menghubungkan ? Symbols.progress_activity : Symbols.near_me,
                    height: 64,
                    onPressed: _menghubungkan ? null : () => _selesai(izinkan: true),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _menghubungkan ? null : () => _selesai(izinkan: false),
                    style: TextButton.styleFrom(minimumSize: const Size.fromHeight(AppSpacing.touch)),
                    child: const Text('Nanti Saja, Lewati'),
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

class _IzinCard extends StatelessWidget {
  const _IzinCard({required this.icon, required this.iconBg, required this.judul, required this.isi});

  final IconData icon;
  final Color iconBg;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(icon, color: AppColors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: AppTypography.headlineSm.copyWith(fontSize: 19)),
                const SizedBox(height: 4),
                Text(isi, style: AppTypography.bodyMd.copyWith(fontSize: 15, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
