import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

const _kOnboardingSelesai = 'onboarding_selesai';

/// Apakah pengguna sudah melewati layar 01–03.
final onboardingSelesaiProvider = NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(_kOnboardingSelesai) ?? false;

  Future<void> selesai() async {
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(_kOnboardingSelesai, true);
  }
}
