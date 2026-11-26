import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

class KontakDarurat {
  const KontakDarurat(this.nama, this.peran, this.nomor, this.ikon, this.jenis);

  final String nama;
  final String peran;
  final String nomor;
  final IconData ikon;

  /// 0 = basecamp (navy), 1 = SAR (oranye), 2 = nasional (merah)
  final int jenis;
}

/// Direktori kontak darurat (layar 16).
///
/// Nomor basecamp & SAR di bawah masih contoh dan WAJIB diverifikasi sebelum rilis
/// (fase data PRD). Hanya 112 yang merupakan nomor darurat nasional resmi.
abstract final class KontakDaruratKatalog {
  static const kontak = [
    KontakDarurat('Basecamp Lembanna', 'Pemandu / relawan (contoh)', '0812-4231-9988', Symbols.cabin, 0),
    KontakDarurat('Basarnas / SAR Sulsel', 'Siaga bencana & evakuasi (contoh)', '(0411) 556-557', Symbols.emergency, 1),
    KontakDarurat('Nomor Darurat Nasional', 'Bebas pulsa / layanan darurat', '112', Symbols.sos, 2),
  ];
}
