import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Tombol kontrol peta 56×56 di sisi kanan: lapisan, lokasi saya, layar penuh, zoom.
class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    this.onLayers,
    this.onLokasi,
    this.onTujuan,
    this.onLayarPenuh,
    this.layarPenuh = false,
    this.onZoomIn,
    this.onZoomOut,
  });

  final VoidCallback? onLayers;
  final VoidCallback? onLokasi;

  /// Navigasi ke titik / kembali lewat jejak.
  final VoidCallback? onTujuan;
  final VoidCallback? onLayarPenuh;

  /// Sedang dalam mode layar penuh (ikon & label berubah menjadi keluar).
  final bool layarPenuh;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (onLayers != null) MapButton(icon: Symbols.layers, label: 'Jenis peta', onTap: onLayers!),
        if (onLokasi != null) ...[
          const SizedBox(height: 10),
          MapButton(icon: Symbols.my_location, label: 'Posisi saya', onTap: onLokasi!),
        ],
        if (onTujuan != null) ...[
          const SizedBox(height: 10),
          MapButton(icon: Symbols.near_me, label: 'Navigasi ke titik', onTap: onTujuan!),
        ],
        if (onLayarPenuh != null) ...[
          const SizedBox(height: 10),
          MapButton(
            icon: layarPenuh ? Symbols.fullscreen_exit : Symbols.fullscreen,
            label: layarPenuh ? 'Keluar layar penuh' : 'Layar penuh',
            onTap: onLayarPenuh!,
          ),
        ],
        if (onZoomIn != null) ...[
          const SizedBox(height: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              children: [
                MapButton(icon: Symbols.add, label: 'Perbesar', onTap: onZoomIn!, flat: true),
                const SizedBox(width: 32, child: Divider()),
                MapButton(icon: Symbols.remove, label: 'Perkecil', onTap: onZoomOut!, flat: true),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class MapButton extends StatelessWidget {
  const MapButton({super.key, required this.icon, required this.label, required this.onTap, this.flat = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final button = Tooltip(
      message: label,
      child: Material(
        color: flat ? Colors.transparent : AppColors.white,
        shape: flat
            ? const RoundedRectangleBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: const BorderSide(color: AppColors.border),
              ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: SizedBox(
            width: AppSpacing.touch,
            height: AppSpacing.touch,
            child: Icon(icon, color: AppColors.navy, size: 26),
          ),
        ),
      ),
    );
    if (flat) return button;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.lg), boxShadow: AppColors.softShadow),
      child: button,
    );
  }
}
