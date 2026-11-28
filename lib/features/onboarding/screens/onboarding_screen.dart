import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons.dart';
import '../onboarding_state.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_parts.dart';

//// Layar 01 (Navigasi Tanpa Sinyal) dan 02 (Unduh Peta Sebelum Berangkat).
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
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, 8, 0),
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
                    if (pertama) const SummitIllustration() else const DownloadIllustration(),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      pertama ? 'Navigasi Tanpa Sinyal' : 'Unduh Peta Sebelum Berangkat',
                      textAlign: TextAlign.center,
                      style: AppTypography.headlineLg.copyWith(fontSize: 28, color: AppColors.ink),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      pertama
                          ? 'Peta, jalur, dan posisi GPS tetap berjalan di tengah hutan, tanpa koneksi internet.'
                          : 'Unduh peta gunung selagi ada sinyal di rumah atau basecamp. Di jalur, semuanya jalan offline.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyLg.copyWith(height: 1.55),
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
                onPressed: () => context.push(pertama ? Routes.onboarding2 : Routes.izinLokasi),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
