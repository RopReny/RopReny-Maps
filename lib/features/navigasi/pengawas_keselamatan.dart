import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_colors.dart';
import '../cuaca/cuaca_service.dart';
import '../profil/pengaturan_state.dart';
import 'baterai_provider.dart';
import 'rekaman_notifier.dart';
import 'waktu_terang_provider.dart';

/// Memantau baterai, waktu terbenam, dan jam putar balik selama aplikasi terbuka,
/// lalu memberi peringatan (getar + suara + dialog) dari tab mana pun.
class PengawasKeselamatan extends ConsumerStatefulWidget {
  const PengawasKeselamatan({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PengawasKeselamatan> createState() => _PengawasKeselamatanState();
}

class _PengawasKeselamatanState extends ConsumerState<PengawasKeselamatan> {
  /// Peringatan yang sudah tampil (agar tidak berulang). Kunci menyertakan tanggal bila harian.
  final _sudah = <String>{};

  String get _hariIni {
    final n = ref.read(jamSekarangProvider)();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> _peringatkan({
    required String kunci,
    required IconData ikon,
    required Color warna,
    required String judul,
    required String isi,
    String? labelAksi,
    VoidCallback? aksi,
  }) async {
    if (!_sudah.add(kunci) || !mounted) return;
    await HapticFeedback.vibrate();
    await SystemSound.play(SystemSoundType.alert);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(ikon, color: warna, size: 36),
        title: Text(judul, textAlign: TextAlign.center),
        content: Text(isi),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(aksi == null ? 'Mengerti' : 'Nanti')),
          if (aksi != null)
            FilledButton(
              onPressed: () {
                Navigator.pop(c);
                aksi();
              },
              child: Text(labelAksi!),
            ),
        ],
      ),
    );
  }

  void _gantiKeSuperHemat() {
    final p = ref.read(pengaturanProvider);
    ref.read(pengaturanProvider.notifier).simpan(p.copyWith(interval: IntervalGps.ultra));
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text('Interval GPS diganti ke ${IntervalGps.ultra.label}.')));
  }

  void _periksaBaterai(InfoBaterai? b) {
    if (b == null) return;
    if (b.mengisi) {
      // Setelah diisi ulang, peringatan boleh muncul lagi di siklus berikutnya.
      _sudah.removeWhere((k) => k.startsWith('baterai'));
      return;
    }
    final superHemat = ref.read(pengaturanProvider).interval == IntervalGps.ultra;
    if (b.kritis) {
      _peringatkan(
        kunci: 'baterai15',
        ikon: Symbols.battery_alert,
        warna: AppColors.red,
        judul: 'Baterai ${b.level}% — kritis',
        isi:
            'Simpan daya untuk navigasi turun & panggilan darurat: redupkan layar, matikan Bluetooth/data '
            'yang tidak perlu, dan pakai power bank bila ada.${superHemat ? '' : ' Ganti interval GPS ke Super hemat?'}',
        labelAksi: superHemat ? null : 'Super hemat',
        aksi: superHemat ? null : _gantiKeSuperHemat,
      );
    } else if (b.lemah) {
      _peringatkan(
        kunci: 'baterai30',
        ikon: Symbols.battery_3_bar,
        warna: AppColors.orangeInk,
        judul: 'Baterai ${b.level}%',
        isi: superHemat
            ? 'Baterai mulai menipis. Pertimbangkan isi daya dari power bank.'
            : 'Baterai mulai menipis. Ganti interval GPS ke Super hemat agar rekaman bertahan lebih lama?',
        labelAksi: superHemat ? null : 'Super hemat',
        aksi: superHemat ? null : _gantiKeSuperHemat,
      );
    }
  }

  void _periksaWaktu() {
    final rekaman = ref.read(rekamanProvider);
    if (!rekaman.aktif) return;
    final sekarang = ref.read(jamSekarangProvider)();

    final pb = ref.read(putarBalikProvider);
    if (pb != null && !rekaman.sudahPuncak) {
      final batas = DateTime(sekarang.year, sekarang.month, sekarang.day, pb.hour, pb.minute);
      if (!sekarang.isBefore(batas)) {
        _peringatkan(
          kunci: 'putarBalik-$_hariIni',
          ikon: Symbols.u_turn_left,
          warna: AppColors.red,
          judul: 'Waktunya putar balik (${formatTimeOfDay(pb)})',
          isi:
              'Kamu belum mencapai puncak dan sudah melewati jam putar balik yang kamu tetapkan. '
              'Turun sekarang agar tiba di basecamp sebelum gelap.',
        );
      }
    }

    final m = ref.read(matahariProvider);
    if (m != null) {
      final sisa = sisaTerang(m.terbenam, sekarang);
      if (sisa > Duration.zero && sisa <= const Duration(hours: 1)) {
        _peringatkan(
          kunci: 'gelap-$_hariIni',
          ikon: Symbols.wb_twilight,
          warna: AppColors.orangeInk,
          judul: 'Gelap dalam ${sisa.inMinutes} menit',
          isi:
              'Matahari terbenam pukul ${jamMenit(m.terbenam)}. Siapkan headlamp, pakai jaket, dan '
              'pastikan rombongan tetap berdekatan.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(bateraiProvider, (_, b) => _periksaBaterai(b));
    ref.listen(detakMenitProvider, (_, _) => _periksaWaktu());
    ref.listen(rekamanProvider.select((r) => r.aktif), (_, aktif) {
      if (aktif) _periksaWaktu();
    });
    return widget.child;
  }
}
