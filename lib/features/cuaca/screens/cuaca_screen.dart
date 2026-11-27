import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../cuaca_service.dart';

String _jam(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Layar 15 — Prakiraan Cuaca (Open-Meteo, tersimpan offline).
class CuacaScreen extends ConsumerWidget {
  const CuacaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunungId = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final gunung = ref.watch(gunungProvider(gunungId));
    final async = ref.watch(cuacaProvider(gunungId));
    final data = async.value;
    ref.watch(detakMenitProvider); // label waktu ikut berjalan tiap menit
    final (labelStatus, nadaStatus) = switch (data) {
      null => (async.isLoading ? 'Mengambil data…' : 'Belum ada data', ChipTone.neutral),
      CuacaGunung(memuat: true) => ('Memperbarui…', ChipTone.info),
      CuacaGunung(offline: true) => ('Offline · data ${waktuLalu(data.diambil)}', ChipTone.warning),
      _ => ('Langsung · ${waktuLalu(data.diambil)}', ChipTone.success),
    };
    final waktuKondisi = data?.puncak.waktu;

    Future<void> perbarui() async {
      final pesan = await ref.read(cuacaProvider(gunungId).notifier).perbarui();
      if (pesan != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
      }
    }

    return Scaffold(
      appBar: const TabAppBar(title: 'Prakiraan Cuaca'),
      body: TarikSegarkan(
        onRefresh: perbarui,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
          children: [
            Row(
              children: [
                const Spacer(),
                Flexible(
                  child: StatusChip(label: labelStatus, tone: nadaStatus, dot: true),
                ),
                IconButton(tooltip: 'Perbarui', onPressed: perbarui, icon: const Icon(Symbols.refresh)),
              ],
            ),
            const SizedBox(height: 12),
            Text('Cuaca', style: AppTypography.headlineLg),
            Text(
              waktuKondisi == null
                  ? 'Diperbarui otomatis tiap 10 menit saat ada sinyal, tersimpan untuk dipakai offline'
                  : 'Kondisi pukul ${_jam(waktuKondisi)} · diperbarui otomatis tiap 10 menit saat ada sinyal',
              style: AppTypography.bodyMd,
            ),
            const SizedBox(height: AppSpacing.md),
            if (data == null)
              _Kosong(memuat: async.isLoading, onPerbarui: perbarui)
            else ...[
              _HeroCuaca(nama: gunung?.nama ?? '', zona: data.puncak, semua: data.zona),
              const SizedBox(height: AppSpacing.md),
              _Peringatan(zona: data.puncak),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  const Icon(Symbols.schedule, color: AppColors.navy),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Prakiraan Per Jam (Puncak)', style: AppTypography.headlineSm)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: (data.puncak.perJam.length / 2).ceil().clamp(0, 12),
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final j = data.puncak.perJam[i * 2];
                    return _KartuJam(data: j, sorot: j.waktu.hour >= 2 && j.waktu.hour <= 5);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  const Icon(Symbols.altitude, color: AppColors.navy),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Cuaca Sesuai Zona Ketinggian', style: AppTypography.headlineSm)),
                ],
              ),
              const SizedBox(height: 12),
              for (final z in data.zona) ...[_KartuZona(zona: z), const SizedBox(height: 10)],
              const SizedBox(height: 6),
              const _KondisiBarometer(),
            ],
            const SizedBox(height: AppSpacing.md),
            const SizedBox(height: 8),
            Center(child: Text('Data cuaca: Open-Meteo.com (CC BY 4.0)', style: AppTypography.bodySm)),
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
    child: Column(
      children: [
        if (memuat)
          const CircularProgressIndicator()
        else
          const Icon(Symbols.cloud_off, size: 40, color: AppColors.inkVariant),
        const SizedBox(height: 12),
        Text(
          memuat
              ? 'Mengambil prakiraan cuaca…'
              : 'Belum ada prakiraan tersimpan. Sambungkan ke internet di basecamp lalu perbarui — '
                    'data akan tetap tersedia tanpa sinyal di jalur.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMd,
        ),
        if (!memuat) ...[
          const SizedBox(height: 12),
          SoftButton(label: 'Perbarui Sekarang', icon: Symbols.refresh, onPressed: onPerbarui),
        ],
      ],
    ),
  );
}

class _HeroCuaca extends StatelessWidget {
  const _HeroCuaca({required this.nama, required this.zona, required this.semua});

  final String nama;
  final CuacaZona zona;
  final List<CuacaZona> semua;

  @override
  Widget build(BuildContext context) {
    final k = kondisiWmo(zona.kode);
    Widget kecil(IconData ikon, String label, String nilai) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.base),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, size: 14, color: AppColors.white.withValues(alpha: 0.7)),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(nilai, style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.white, letterSpacing: 0)),
          ],
        ),
      ),
    );

    final elevMin = semua.map((z) => z.elevasi).reduce((a, b) => a < b ? a : b);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.card, boxShadow: AppColors.softShadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'ELEVASI ${Fmt.ribuan(elevMin)}–${Fmt.ribuan(zona.elevasi)} MDPL',
                        style: AppTypography.labelSm.c(AppColors.white),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(nama, style: AppTypography.headlineMd.c(AppColors.white)),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(k.ikon, color: AppColors.white, size: 30),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${zona.suhu.round()}°C',
                style: AppTypography.displayLg.copyWith(color: AppColors.white, fontSize: 44, height: 1.1),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(k.label, style: AppTypography.bodyLg.c(AppColors.white)),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('SENSASI', style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.7))),
                  Text('${zona.sensasi.round()}°C', style: AppTypography.telemetryMd.c(AppColors.orangeSoft)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              kecil(Symbols.air, 'Angin', '${zona.angin.round()} km/j ${arahAngin(zona.arahAngin)}'),
              const SizedBox(width: 6),
              kecil(Symbols.humidity_mid, 'Lembap', '${zona.lembap}%'),
              const SizedBox(width: 6),
              kecil(Symbols.wb_sunny, 'Indeks UV', zona.uv.toStringAsFixed(0)),
            ],
          ),
        ],
      ),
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
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: AppColors.greenSoft, borderRadius: AppRadius.card),
        child: Row(
          children: [
            const Icon(Symbols.check_circle, color: AppColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Tidak ada peringatan cuaca ekstrem di puncak untuk 24 jam ke depan.',
                style: AppTypography.bodyMd.c(AppColors.ink),
              ),
            ),
          ],
        ),
      );
    }
    final tebal = AppTypography.bodyMd.w(700).c(AppColors.ink);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft.withValues(alpha: 0.7),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: const Icon(Symbols.warning, color: AppColors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PERINGATAN PUNCAK 24 JAM', style: AppTypography.labelMd.c(AppColors.orangeInk)),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    style: AppTypography.bodyMd.c(AppColors.ink),
                    children: [
                      if (dingin) ...[
                        const TextSpan(text: 'Suhu turun hingga '),
                        TextSpan(text: '${zona.suhuMin24.round()}°C', style: tebal),
                        const TextSpan(text: '. '),
                      ],
                      if (angin) ...[
                        const TextSpan(text: 'Angin kencang hingga '),
                        TextSpan(text: '${zona.anginMaks24.round()} km/j', style: tebal),
                        const TextSpan(text: '. '),
                      ],
                      if (hujan) ...[
                        const TextSpan(text: 'Peluang hujan '),
                        TextSpan(text: '${zona.hujanMaks24}%', style: tebal),
                        const TextSpan(text: '. '),
                      ],
                      const TextSpan(text: 'Siapkan jaket windproof dan pakaian kering untuk mencegah hipotermia.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuJam extends StatelessWidget {
  const _KartuJam({required this.data, required this.sorot});

  final CuacaJam data;

  /// Jam dini hari (summit push).
  final bool sorot;

  @override
  Widget build(BuildContext context) {
    final k = kondisiWmo(data.kode);
    final fg = sorot ? AppColors.white : AppColors.ink;
    final jam = '${data.waktu.hour.toString().padLeft(2, '0')}:00';
    return Container(
      width: 112,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: sorot ? AppColors.navy : AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: sorot ? AppColors.navy : AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(sorot ? 'Summit $jam' : jam, style: AppTypography.bodySm.c(fg)),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: sorot ? AppColors.white.withValues(alpha: 0.15) : AppColors.card,
              shape: BoxShape.circle,
            ),
            child: Icon(k.ikon, color: sorot ? AppColors.white : AppColors.navy, size: 22),
          ),
          Text('${data.suhu.round()}°C', style: AppTypography.telemetryMd.c(sorot ? AppColors.white : AppColors.navy)),
          Text(
            data.hujanPersen >= 30 ? 'Hujan ${data.hujanPersen}%' : k.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(
              fontSize: 12,
              color: sorot ? AppColors.orangeSoft : (data.hujanPersen >= 30 ? AppColors.red : AppColors.inkVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuZona extends StatelessWidget {
  const _KartuZona({required this.zona});

  final CuacaZona zona;

  @override
  Widget build(BuildContext context) {
    final waspada = zona.suhu <= 10 || zona.angin >= 30;
    final ideal = zona.suhu >= 15 && zona.angin < 20 && zona.kode < 50;
    final (bg, fg, status) = waspada
        ? (AppColors.orangeSoft, AppColors.orangeInk, 'Waspada')
        : ideal
        ? (AppColors.greenSoft, AppColors.green, 'Ideal')
        : (AppColors.navySoft, AppColors.navy, 'Stabil');
    final ikon = switch (zona.label) {
      'Puncak' => Symbols.flag,
      'Camp Area' => Symbols.cabin,
      _ => Symbols.home,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(ikon, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(zona.nama, style: AppTypography.titleMd.copyWith(fontSize: 17)),
                    StatusChip(label: zona.label),
                  ],
                ),
                Text('${Fmt.mdpl(zona.elevasi)} • ${kondisiWmo(zona.kode).label}', style: AppTypography.bodySm),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${zona.suhu.round()}°C', style: AppTypography.telemetryLg.c(AppColors.ink)),
              Text(status, style: AppTypography.labelMd.copyWith(color: fg, letterSpacing: 0)),
            ],
          ),
        ],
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
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 130,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/cuaca_kabut.jpg', fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Row(
                    children: [
                      const Icon(Symbols.visibility, color: AppColors.white, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kabut bisa turun cepat di atas 2.000 mdpl. Tetap di jalur dan pantau kompas.',
                          style: AppTypography.labelMd.copyWith(color: AppColors.white, letterSpacing: 0),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tekanan == null
                        ? 'Ponsel ini tidak memiliki barometer'
                        : 'Tekanan udara saat ini (barometer ponsel)',
                    style: AppTypography.bodySm,
                  ),
                ),
                Text(
                  tekanan == null ? '--' : '${tekanan.toStringAsFixed(0)} hPa',
                  style: AppTypography.labelMd.copyWith(color: AppColors.ink, letterSpacing: 0),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
