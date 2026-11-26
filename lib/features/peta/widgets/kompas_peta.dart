import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../kompas/widgets/compass_dial.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../../navigasi/tujuan_provider.dart';
import '../peta_state.dart';

/// Kompas mini di atas peta, tersambung ke sensor & navigasi.
/// Ketuk: ganti mode rotasi peta. Tekan lama: buka layar Kompas.
class KompasPeta extends ConsumerWidget {
  const KompasPeta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ikutiArah = ref.watch(ikutiArahProvider);
    final arah = ref.watch(arahProvider).value ?? ref.watch(posisiProvider).value?.arahGerak;
    final tujuan = ref.watch(navTujuanProvider.select((n) => n?.bearing));
    final target = tujuan ?? ref.watch(navigasiProvider.select((n) => n?.bearingKePos));
    return MiniCompass(
      heading: arah ?? 0,
      target: target ?? 0,
      ikutiArah: ikutiArah,
      onTap: () {
        HapticFeedback.selectionClick();
        ref.read(ikutiArahProvider.notifier).toggle();
      },
      onLongPress: () => context.push(Routes.kompas),
    );
  }
}
