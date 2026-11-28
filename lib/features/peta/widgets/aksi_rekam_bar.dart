import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../navigasi/rekaman_notifier.dart';

// Baris aksi bawah peta: tandai titik, rekam jejak, SOS (layar 09).
class AksiRekamBar extends ConsumerWidget {
  const AksiRekamBar({
    super.key,
    required this.onTandai,
    required this.onMulai,
    required this.onSelesai,
    required this.onSos,
  });

  final VoidCallback onTandai;
  final VoidCallback onMulai;
  final VoidCallback onSelesai;
  final VoidCallback onSos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(rekamanProvider);
    final notifier = ref.read(rekamanProvider.notifier);
    final (judul, nilai, aksi, warna) = switch (r.status) {
      StatusRekam.idle => ('Siap merekam', 'Mulai Rekam', 'Mulai', AppColors.navy),
      StatusRekam.merekam => ('Merekam jalur', formatDurasi(r.durasi), 'Tahan untuk selesai', AppColors.orangeInk),
      StatusRekam.jeda => ('Dijeda', formatDurasi(r.durasi), 'Lanjut', AppColors.inkVariant),
    };

    return SizedBox(
      height: 80,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: onTandai,
              child: const SizedBox(
                width: 64,
                child: Tooltip(
                  message: 'Tandai titik',
                  child: Icon(Symbols.add_location_alt, color: AppColors.navy, size: 28),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              label: r.aktif ? 'Rekaman. Ketuk untuk jeda atau lanjut, tekan lama untuk selesai.' : 'Mulai rekam jejak',
              child: Material(
                color: warna,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  onTap: switch (r.status) {
                    StatusRekam.idle => onMulai,
                    StatusRekam.merekam => () {
                      notifier.jeda();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Rekaman dijeda. Tekan lama untuk menyelesaikan pendakian.')),
                      );
                    },
                    StatusRekam.jeda => notifier.lanjut,
                  },
                  onLongPress: r.aktif ? onSelesai : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          r.status == StatusRekam.idle ? Symbols.radio_button_checked : Symbols.fiber_manual_record,
                          color: AppColors.white,
                          fill: 1,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                judul,
                                maxLines: 1,
                                style: AppTypography.bodySm.w(500).c(AppColors.white.withValues(alpha: 0.9)),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(nilai, style: AppTypography.telemetryMd.c(AppColors.white)),
                              ),
                            ],
                          ),
                        ),
                        if (r.status != StatusRekam.idle)
                          Text(aksi, style: AppTypography.bodySm.w(500).c(AppColors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: AppColors.red,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: onSos,
              child: SizedBox(
                width: 64,
                child: Center(child: Text('SOS', style: AppTypography.bodyLg.w(700).c(AppColors.white))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
