import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/rute_jalan.dart';
import '../../../core/widgets/buttons.dart';
import '../../../data/models/jalur.dart';
import '../../kompas/widgets/compass_dial.dart';
import '../../navigasi/baterai_provider.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../../navigasi/tujuan_provider.dart';
import '../../navigasi/waktu_terang_provider.dart';
import '../map/penanda_peta.dart';
import '../../jalur/rencana_state.dart';
import '../peta_state.dart';

String _durasiSingkat(Duration d) {
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  return '${d.inHours}j ${d.inMinutes % 60}m';
}

/// Pil baterai di header: level + perkiraan sisa waktu pakai.
class BateraiPill extends ConsumerWidget {
  const BateraiPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bateraiProvider);
    if (b == null) return const SizedBox.shrink();
    final warna = b.mengisi
        ? AppColors.green
        : b.kritis
        ? AppColors.red
        : b.lemah
        ? AppColors.orangeInk
        : AppColors.inkVariant;
    final ikon = b.mengisi
        ? Symbols.battery_charging_full
        : b.level > 80
        ? Symbols.battery_full
        : b.level > 50
        ? Symbols.battery_5_bar
        : b.level > 30
        ? Symbols.battery_3_bar
        : b.level > 15
        ? Symbols.battery_2_bar
        : Symbols.battery_alert;
    final sisa = b.sisa == null ? '' : ' · ±${_durasiSingkat(b.sisa!)}';
    return Semantics(
      label: 'Baterai ${b.level} persen${b.sisa == null ? '' : ', perkiraan sisa ${_durasiSingkat(b.sisa!)}'}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 16, color: warna),
            const SizedBox(width: 3),
            Text(
              '${b.level}%$sisa',
              style: AppTypography.labelMd.copyWith(color: warna, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Strip waktu terang: jam terbenam, sisa terang, dan jam putar balik (ketuk untuk mengatur).
class StripWaktuTerang extends ConsumerWidget {
  const StripWaktuTerang({super.key});

  Future<void> _aturPutarBalik(BuildContext context, WidgetRef ref) async {
    final saran = ref.read(saranPutarBalikProvider);
    final sekarang = ref.read(putarBalikProvider);
    final pilihan = await showModalBottomSheet<(bool, TimeOfDay?)>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Jam Putar Balik', style: AppTypography.headlineSm),
              const SizedBox(height: 6),
              Text(
                'Bila belum sampai puncak pada jam ini, aplikasi mengingatkanmu untuk turun agar tidak '
                'kemalaman di jalur.${saran == null ? '' : ' Saran: ${formatTimeOfDay(saran)} '
                          '(terbenam − perkiraan waktu turun − cadangan 1 jam).'}',
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: AppSpacing.md),
              if (saran != null)
                ListTile(
                  leading: const Icon(Symbols.auto_awesome, color: AppColors.orangeInk),
                  title: Text('Pakai saran ${formatTimeOfDay(saran)}'),
                  onTap: () => Navigator.pop(c, (true, saran)),
                ),
              ListTile(
                leading: const Icon(Symbols.schedule, color: AppColors.navy),
                title: const Text('Pilih jam sendiri…'),
                onTap: () async {
                  final t = await showTimePicker(
                    context: c,
                    initialTime: sekarang ?? saran ?? const TimeOfDay(hour: 13, minute: 0),
                    helpText: 'Jam putar balik',
                  );
                  if (t != null && c.mounted) Navigator.pop(c, (true, t));
                },
              ),
              if (sekarang != null)
                ListTile(
                  leading: const Icon(Symbols.alarm_off, color: AppColors.red),
                  title: const Text('Matikan pengingat putar balik'),
                  onTap: () => Navigator.pop(c, (true, null)),
                ),
            ],
          ),
        ),
      ),
    );
    if (pilihan != null && pilihan.$1) ref.read(putarBalikProvider.notifier).atur(pilihan.$2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(matahariProvider);
    final pb = ref.watch(putarBalikProvider);
    if (m == null) return const SizedBox.shrink();
    final sisa = sisaTerang(m.terbenam, ref.watch(jamSekarangProvider)());
    final gelap = sisa <= Duration.zero;
    final mepet = !gelap && sisa <= const Duration(hours: 2);
    final warna = gelap || mepet ? AppColors.orangeInk : AppColors.inkVariant;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: mepet || gelap ? AppColors.orangeSoft.withValues(alpha: 0.5) : AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Icon(gelap ? Symbols.dark_mode : Symbols.wb_twilight, size: 20, color: warna),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    gelap
                        ? 'Sudah gelap · terbit ${jamMenit(m.terbit.add(const Duration(days: 1)))}'
                        : 'Terbenam ${jamMenit(m.terbenam)} · ${_durasiSingkat(sisa)} lagi',
                    style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: pb == null ? AppColors.card : AppColors.navy,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => _aturPutarBalik(context, ref),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Symbols.u_turn_left, size: 18, color: pb == null ? AppColors.navy : AppColors.white),
                  const SizedBox(width: 6),
                  Text(
                    pb == null ? 'Putar balik' : formatTimeOfDay(pb),
                    style: AppTypography.labelMd.copyWith(
                      fontSize: 13,
                      letterSpacing: 0,
                      color: pb == null ? AppColors.navy : AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu navigasi ke tujuan bebas (titik/waypoint atau kembali menyusuri jejak).
class TujuanCard extends ConsumerWidget {
  const TujuanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tujuan = ref.watch(tujuanProvider);
    final nav = ref.watch(navTujuanProvider);
    final arahHp = ref.watch(arahProvider).value ?? ref.watch(posisiProvider).value?.arahGerak;
    ref.listen(navTujuanProvider.select((n) => n?.sampai ?? false), (sebelum, sampai) {
      if (sampai && sebelum == false) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tiba di ${tujuan?.nama ?? 'tujuan'}.')));
      }
    });
    if (tujuan == null) return const SizedBox.shrink();
    final jejak = tujuan is TujuanJejak;
    final jalur = tujuan is TujuanJalur;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.orange, width: 2),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(jejak ? Symbols.u_turn_left : Symbols.near_me, color: AppColors.orangeInk, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  jejak
                      ? 'KEMBALI MENYUSURI JEJAK'
                      : jalur
                      ? 'MENYUSURI JALUR'
                      : 'NAVIGASI KE TITIK',
                  style: AppTypography.labelSm.copyWith(color: AppColors.orangeInk),
                ),
              ),
              TextButton.icon(
                onPressed: () => ref.read(tujuanProvider.notifier).hapus(),
                icon: const Icon(Symbols.close, size: 18),
                label: const Text('Berhenti'),
              ),
            ],
          ),
          Text(tujuan.nama, style: AppTypography.headlineSm),
          const SizedBox(height: 10),
          if (nav == null)
            Text('Menunggu posisi GPS…', style: AppTypography.bodyMd)
          else if (nav.sampai)
            Text('Kamu sudah tiba (±25 m).', style: AppTypography.bodyMd.copyWith(color: AppColors.green))
          else
            Row(
              children: [
                // Panah relatif terhadap arah hadap ponsel: lurus ke atas = jalan lurus.
                Transform.rotate(
                  angle: ((nav.bearing - (arahHp ?? 0)) * 3.1415926535 / 180),
                  child: const Icon(Symbols.navigation, size: 44, color: AppColors.orange, fill: 1),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${Fmt.km(nav.jarakM / 1000)} · ${formatEta(nav.eta)}', style: AppTypography.telemetryMd),
                      Text(
                        'Arah ${nav.bearing.round()}° ${arahMataAngin(nav.bearing, singkat: true)}'
                        '${jejak
                            ? ' · menyusuri jejakmu'
                            : jalur
                            ? ' · ikuti kelokan jalur'
                            : ' · garis lurus'}',
                        style: AppTypography.bodySm,
                      ),
                      if (nav.menyusuri && nav.diLuarGarisM > ambangLuarGarisM)
                        Text(
                          'Kamu ${nav.diLuarGarisM.round()} m dari ${jejak ? 'jejak' : 'jalur'} — kembali dulu ke ${jejak ? 'jejak' : 'jalur'}.',
                          style: AppTypography.bodySm.copyWith(color: AppColors.red),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Lembar pilihan tujuan navigasi: kembali lewat jejak, titik jalur, atau titik yang ditandai.
Future<void> showPilihTujuanSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => FractionallySizedBox(heightFactor: 0.8, child: _PilihTujuan(onPilih: () => Navigator.pop(c))),
  );
}

class _PilihTujuan extends ConsumerWidget {
  const _PilihTujuan({required this.onPilih});

  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rekaman = ref.watch(rekamanProvider);
    final jalur = ref.watch(jalurAktifProvider);
    final waypoint = ref.watch(titikGunungProvider(ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault));
    final posisi = ref.watch(posisiProvider).value?.titik;
    String jarak(LatLon t) => posisi == null ? '' : Fmt.km(Geo.jarak(posisi, t) / 1000);

    /// Jarak menyusuri jalur ke pos (bukan garis lurus).
    String jarakJalur(PosPendakian p) {
      final j = jalur;
      final target = j?.pos.where((x) => x.pos.nama == p.nama).firstOrNull;
      if (posisi == null || j == null || target == null) return '';
      final pr = Geo.proyeksi(posisi, j.garis);
      return '${Fmt.km(((target.sepanjangM - pr.sepanjang).abs() + pr.jarakKeGaris) / 1000)} menyusuri jalur';
    }

    void pilih(TujuanNav t) {
      HapticFeedback.selectionClick();
      ref.read(tujuanProvider.notifier).atur(t);
      onPilih();
    }

    final bisaJejak = rekaman.jejak.length >= 2;
    final posJalur = [
      for (final p in jalur?.jalur.pos ?? const <PosPendakian>[])
        if (p.lokasi != null) p,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.lg),
      children: [
        Text('Navigasi ke…', style: AppTypography.headlineSm),
        const SizedBox(height: 4),
        Text(
          'Pos jalur & jejak dipandu menyusuri kelokan jalur; titik tandaan dipandu garis lurus. '
          'Semua tetap berfungsi tanpa sinyal.',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.md),
        Material(
          color: bisaJejak ? AppColors.orangeSoft.withValues(alpha: 0.6) : AppColors.card,
          borderRadius: AppRadius.card,
          child: ListTile(
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: const Icon(Symbols.u_turn_left, color: AppColors.orangeInk, size: 30),
            title: Text('Kembali menyusuri jejak', style: AppTypography.titleMd),
            subtitle: Text(
              bisaJejak
                  ? 'Dipandu mundur lewat jalan yang sudah kamu lalui sampai titik mulai rekam '
                        '(${Fmt.km(rekaman.jarakM / 1000)} terekam).'
                  : 'Tersedia setelah kamu mulai merekam jejak.',
              style: AppTypography.bodySm,
            ),
            enabled: bisaJejak,
            onTap: bisaJejak ? () => pilih(const TujuanJejak()) : null,
          ),
        ),
        if (posJalur.isNotEmpty && posJalur.first.lokasi != null) ...[
          const SizedBox(height: 10),
          Material(
            color: AppColors.card,
            borderRadius: AppRadius.card,
            child: ListTile(
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: const Icon(Symbols.directions_car, color: AppColors.navy, size: 30),
              title: Text('Ke basecamp lewat jalan raya', style: AppTypography.titleMd),
              subtitle: Text(
                'Dari kota: petunjuk arah berkendara di Google Maps (perlu internet).',
                style: AppTypography.bodySm,
              ),
              trailing: const Icon(Symbols.open_in_new, color: AppColors.navy),
              onTap: () {
                onPilih();
                bukaRuteBasecamp(context, ref, posJalur.first.lokasi!);
              },
            ),
          ),
        ],
        if (posJalur.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('TITIK JALUR ${jalur!.jalur.nama.toUpperCase()}', style: AppTypography.labelSm),
          for (final p in posJalur)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IkonPenanda(gayaPos(p.jenis, jalur.jalur.kode), d: 30),
              title: Text(p.nama, style: AppTypography.labelMd.copyWith(fontSize: 15, letterSpacing: 0)),
              subtitle: Text('${Fmt.mdpl(p.elevasi)}  ${jarakJalur(p)}', style: AppTypography.bodySm),
              trailing: const Icon(Symbols.near_me, color: AppColors.navy),
              onTap: () => pilih(TujuanJalur(p.nama)),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text('TITIK YANG KAMU TANDAI', style: AppTypography.labelSm),
        if (waypoint.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Belum ada. Tandai tenda, mata air, atau persimpangan lewat tombol + di bawah peta.',
              style: AppTypography.bodySm,
            ),
          ),
        for (final w in waypoint)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: IkonPenanda(gayaWaypoint(w.kategori), d: 26),
            title: Text(w.nama, style: AppTypography.labelMd.copyWith(fontSize: 15, letterSpacing: 0)),
            subtitle: Text(jarak(LatLon(w.lat, w.lon)), style: AppTypography.bodySm),
            trailing: const Icon(Symbols.near_me, color: AppColors.navy),
            onTap: () => pilih(TujuanTitik(w.nama, LatLon(w.lat, w.lon))),
          ),
      ],
    );
  }
}

/// Tombol petunjuk arah jalan raya ke basecamp jalur aktif (membuka Google Maps).
class TombolRuteBasecamp extends ConsumerWidget {
  const TombolRuteBasecamp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jalur = ref.watch(jalurAktifProvider);
    final basecamp = jalur?.jalur.pos.firstOrNull;
    if (jalur == null || basecamp?.lokasi == null) return const SizedBox.shrink();
    return SoftButton(
      label: 'Rute Jalan ke Basecamp ${jalur.jalur.basecamp.nama}',
      icon: Symbols.directions_car,
      expand: true,
      onPressed: () => bukaRuteBasecamp(context, ref, basecamp!.lokasi!),
    );
  }
}

/// Rute jalan raya dari posisi GPS ponsel (atau posisi terakhir yang diketahui) ke basecamp.
Future<void> bukaRuteBasecamp(BuildContext context, WidgetRef ref, LatLon basecamp) async {
  final asal = ref.read(posisiProvider).value?.titik ?? (await ref.read(lokasiServiceProvider).terakhir())?.titik;
  if (asal == null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Posisi GPS belum didapat — Google Maps akan memakai lokasinya sendiri.')),
    );
  }
  final ok = await bukaRuteJalan(basecamp, asal: asal);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tidak bisa membuka aplikasi peta. Periksa koneksi internet.')));
  }
}
