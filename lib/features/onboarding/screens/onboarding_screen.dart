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
import '../onboarding_state.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_parts.dart';

/// Layar 01 (Navigasi Tanpa Sinyal) dan 02 (Unduh Peta Sebelum Berangkat).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, required this.langkah});

  final int langkah;

  Future<void> _lewati(BuildContext context, WidgetRef ref) async {
    await ref.read(onboardingSelesaiProvider.notifier).selesai();
    if (context.mounted) context.go(Routes.pilihGunung);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pertama = langkah == 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, 8, 0),
              child: Row(
                children: [
                  StepPill(langkah: langkah),
                  const Spacer(),
                  TextButton(onPressed: () => _lewati(context, ref), child: const Text('Lewati')),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.lg),
                child: Column(
                  children: [
                    if (pertama)
                      const SummitIllustration()
                    else
                      const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: DownloadIllustration()),
                    const SizedBox(height: AppSpacing.lg + 4),
                    Text(
                      pertama ? 'Navigasi Tanpa Sinyal' : 'Unduh Peta Sebelum Berangkat',
                      textAlign: TextAlign.center,
                      style: pertama ? AppTypography.displayLg : AppTypography.headlineLg.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      pertama
                          ? 'Peta, jalur, dan posisi GPS tetap berjalan di tengah hutan meski tanpa koneksi internet sama sekali.'
                          : 'Unduh paket peta dan info pos air di rumah dengan WiFi agar siap dipakai offline saat di gunung.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLg.copyWith(fontSize: pertama ? 17 : 16, height: 1.55),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (pertama)
                      const Row(
                        children: [
                          Expanded(
                            child: FeaturePill(icon: Symbols.satellite_alt, label: 'GPS Satelit Multi-Band'),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: FeaturePill(
                              icon: Symbols.battery_saver,
                              label: 'Hemat Daya Ekstrem',
                              iconColor: AppColors.orange,
                            ),
                          ),
                        ],
                      )
                    else
                      AppCard(
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: const Icon(Symbols.cloud_download, color: AppColors.navy, size: 30),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kompresi Ringkas & Cepat',
                                    style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.heading),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ukuran paket hemat ~38 MB per gunung · Bebas kuota di jalur',
                                    style: AppTypography.bodyMd,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    PageDots(aktif: langkah - 1),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, AppSpacing.lg),
              child: PrimaryButton(
                label: 'Lanjut',
                trailingIcon: Symbols.arrow_forward,
                height: 64,
                onPressed: () => context.push(pertama ? Routes.onboarding2 : Routes.izinLokasi),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
