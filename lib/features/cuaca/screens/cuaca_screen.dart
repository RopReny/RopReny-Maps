import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../cuaca_service.dart';

String _jam(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

//// Layar 15 — Prakiraan Cuaca (Open-Meteo, tersimpan offline).
class CuacaScreen extends ConsumerWidget {
  const CuacaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunungId = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final gunung = ref.watch(gunungProvider(gunungId));
    final async = ref.watch(cuacaProvider(gunungId));
    final data = async.value;
    ref.watch(detakMenitProvider); // label waktu ikut berjalan tiap menit
    final (labelStatus, warnaStatus) = switch (data) {
      null => (async.isLoading ? 'Mengambil data…' : 'Belum ada data', AppColors.telemetryGray),
      CuacaGunung(memuat: true) => ('Memperbarui…', AppColors.telemetryGray),
      CuacaGunung(offline: true) => ('Offline · data ${waktuLalu(data.diambil)}', AppColors.orangeInk),
      _ => ('Diperbarui ${waktuLalu(data.diambil)}', AppColors.telemetryGray),
    };

    Future<void> perbarui() async {
      final pesan = await ref.read(cuacaProvider(gunungId).notifier).perbarui();
      if (pesan != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
      }
    }

    return Scaffold(
      appBar: const TabAppBar(title: 'Cuaca'),
      body: TarikSegarkan(
        onRefresh: perbarui,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(gunung?.nama ?? '', style: AppTypography.headlineSm.c(AppColors.ink)),
                      const SizedBox(height: 2),
                      Text(labelStatus, style: AppTypography.bodyMd.c(warnaStatus)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Perbarui',
                  onPressed: perbarui,
                  icon: const Icon(Symbols.refresh, color: AppColors.inkVariant),
                ),
              ],
            ),
            if (data == null)
              _Kosong(memuat: async.isLoading, onPerbarui: perbarui)
            else ...[
              _Sekarang(zona: data.puncak),
              _Peringatan(zona: data.puncak),
              const LabelSeksi('Per jam di puncak'),
              _PerJam(jam: [for (var i = 0; i < data.puncak.perJam.length && i < 24; i += 2) data.puncak.perJam[i]]),
              const CatatanGrup('Jam 02.00–05.00 ditandai sebagai waktu summit.'),
              const LabelSeksi('Menurut ketinggian'),
              GrupDaftar(children: [for (final z in data.zona) _BarisZona(zona: z)]),
              const LabelSeksi('Sensor ponsel'),
              const _KondisiBarometer(),
              const CatatanGrup('Kabut bisa turun cepat di atas 2.000 mdpl. Tetap di jalur dan pantau kompas.'),
            ],
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Text(
                'Data cuaca: Open-Meteo.com (CC BY 4.0)',
                style: AppTypography.bodySm.c(AppColors.telemetryGray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.memuat, required this.onPerbarui});

  final bool memuat;
  final VoidCallback onPerbarui;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl),
    child: Column(
      children: [
        if (memuat) const CircularProgressIndicator(),
        if (memuat) const SizedBox(height: AppSpacing.md),
        Text(
          memuat
              ? 'Mengambil prakiraan cuaca…'
              : 'Belum ada prakiraan tersimpan. Sambungkan ke internet di basecamp lalu perbarui — '
                    'data tetap tersedia tanpa sinyal di jalur.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMd,
        ),
        if (!memuat) ...[
          const SizedBox(height: AppSpacing.md),
          SoftButton(label: 'Perbarui sekarang', onPressed: onPerbarui),
        ],
      ],
    ),
  );
}

/// Kondisi puncak saat ini: angka besar + deret angin, lembap, UV.
class _Sekarang extends StatelessWidget {
  const _Sekarang({required this.zona});

  final CuacaZona zona;

  @override
  Widget build(BuildContext context) {
    final k = kondisiWmo(zona.kode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Puncak · ${Fmt.mdpl(zona.elevasi)}${zona.waktu == null ? '' : ' · pukul ${_jam(zona.waktu!)}'}',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '${zona.suhu.round()}°C',
              style: AppTypography.displayLg.copyWith(fontSize: 56, height: 1.05, color: AppColors.ink),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(k.ikon, size: 22, color: AppColors.inkVariant),
                      const SizedBox(width: 6),
                      Flexible(child: Text(k.label, style: AppTypography.bodyLg.w(600).c(AppColors.ink))),
                    ],
                  ),
                  Text('Terasa ${zona.sensasi.round()}°C', style: AppTypography.bodyMd),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GrupDaftar(
          children: [
            DeretAngka(
              item: [
                ('Angin', '${zona.angin.round()}', 'km/j ${arahAngin(zona.arahAngin)}'),
                ('Kelembapan', '${zona.lembap}', '%'),
                ('Indeks UV', zona.uv.toStringAsFixed(0), null),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _Peringatan extends StatelessWidget {
  const _Peringatan({required this.zona});

  final CuacaZona zona;

  @override
  Widget build(BuildContext context) {
    final dingin = zona.suhuMin24 <= 8;
    final angin = zona.anginMaks24 >= 30;
    final hujan = zona.hujanMaks24 >= 60;
    if (!dingin && !angin && !hujan) {
      return const CatatanGrup('Tidak ada cuaca ekstrem di puncak untuk 24 jam ke depan.');
    }
    final tebal = AppTypography.bodyMd.w(600).c(AppColors.ink);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Symbols.warning, color: AppColors.orangeInk, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Waspada 24 jam ke depan', style: AppTypography.bodyLg.w(600).c(AppColors.ink)),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      style: AppTypography.bodyMd,
                      children: [
                        if (dingin) ...[
                          const TextSpan(text: 'Suhu turun hingga '),
                          TextSpan(text: '${zona.suhuMin24.round()}°C', style: tebal),
                          const TextSpan(text: '. '),
                        ],
                        if (angin) ...[
                          const TextSpan(text: 'Angin hingga '),
                          TextSpan(text: '${zona.anginMaks24.round()} km/j', style: tebal),
                          const TextSpan(text: '. '),
                        ],
                        if (hujan) ...[
                          const TextSpan(text: 'Peluang hujan '),
                          TextSpan(text: '${zona.hujanMaks24}%', style: tebal),
                          const TextSpan(text: '. '),
                        ],
                        const TextSpan(text: 'Bawa jaket tahan angin dan pakaian kering untuk cegah hipotermia.'),
                      ],
                    ),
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

/// Prakiraan per jam: satu grup bergulir horizontal, kolom tanpa kotak masing-masing.
class _PerJam extends StatelessWidget {
  const _PerJam({required this.jam});

  final List<CuacaJam> jam;

  @override
  Widget build(BuildContext context) => GrupDaftar(
    children: [
      SizedBox(
        height: 124,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          itemCount: jam.length,
          itemBuilder: (_, i) {
            final d = jam[i];
            final k = kondisiWmo(d.kode);
            final summit = d.waktu.hour >= 2 && d.waktu.hour <= 5;
            final hujan = d.hujanPersen >= 30;
            return SizedBox(
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${d.waktu.hour.toString().padLeft(2, '0')}:00',
                    style: AppTypography.bodySm.w(summit ? 600 : 400).c(summit ? AppColors.navy : AppColors.telemetryGray),
                  ),
                  const SizedBox(height: 8),
                  Icon(k.ikon, size: 22, color: AppColors.inkVariant, semanticLabel: k.label),
                  const SizedBox(height: 8),
                  Text('${d.suhu.round()}°C', style: AppTypography.telemetrySm),
                  const SizedBox(height: 2),
                  Text(
                    hujan ? '${d.hujanPersen}%' : (summit ? 'Summit' : ' '),
                    style: AppTypography.bodySm.c(hujan ? AppColors.water : AppColors.navy),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

class _BarisZona extends StatelessWidget {
  const _BarisZona({required this.zona});

  final CuacaZona zona;

  @override
  Widget build(BuildContext context) {
    final waspada = zona.suhu <= 10 || zona.angin >= 30;
    final ideal = zona.suhu >= 15 && zona.angin < 20 && zona.kode < 50;
    final status = waspada
        ? 'waspada'
        : ideal
        ? 'ideal'
        : 'stabil';
    return BarisDaftar(
      judul: zona.nama,
      isi: '${Fmt.mdpl(zona.elevasi)} · ${kondisiWmo(zona.kode).label} · $status',
      akhir: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Text('${zona.suhu.round()}°C', style: AppTypography.telemetryMd),
      ),
    );
  }
}

/// Tekanan udara langsung dari barometer ponsel (tidak butuh internet).
class _KondisiBarometer extends ConsumerWidget {
  const _KondisiBarometer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tekanan = ref.watch(tekananProvider).value;
    return GrupDaftar(
      children: [
        BarisNilai(
          label: tekanan == null ? 'Barometer tidak tersedia' : 'Tekanan udara',
          nilai: tekanan == null ? '–' : '${tekanan.toStringAsFixed(0)} hPa',
        ),
      ],
    );
  }
}
