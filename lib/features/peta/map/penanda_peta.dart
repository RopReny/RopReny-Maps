import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/jalur.dart';
import '../peta_state.dart';

/// Gaya ikon penanda di peta: lingkaran berwarna (titik resmi jalur) atau
/// pin tetes (titik pribadi yang ditandai pendaki).
class GayaPenanda {
  const GayaPenanda(this.id, this.ikon, this.warna, this.label, {this.pin = false});

  /// Nama gambar di gaya peta.
  final String id;
  final IconData ikon;
  final Color warna;
  final String label;
  final bool pin;
}

/// Penanda titik resmi jalur. Pos biasa memakai warna jalurnya (A/B/C).
/// Kode jalur yang punya ikon pos sendiri; kode setelah F memakai warna D/E/F bergiliran (sama dengan [AppColors.trail]).
String kodeIkonJalur(String kode) =>
    'ABCDEF'.contains(kode) && kode.length == 1 ? kode : String.fromCharCode(68 + kode.codeUnitAt(0) % 3);

GayaPenanda gayaPos(JenisPos jenis, String kodeJalur) => switch (jenis) {
  JenisPos.basecamp => const GayaPenanda('ik-basecamp', Symbols.cabin, AppColors.green, 'Basecamp'),
  JenisPos.pos => GayaPenanda(
    'ik-pos-${kodeIkonJalur(kodeJalur)}',
    Symbols.flag_circle,
    AppColors.trail(kodeIkonJalur(kodeJalur)),
    'Pos',
  ),
  JenisPos.camp => const GayaPenanda('ik-camp', Symbols.camping, AppColors.earth, 'Area camp'),
  JenisPos.shelter => const GayaPenanda('ik-shelter', Symbols.cottage, Color(0xFF5D6D7E), 'Shelter / pondok'),
  JenisPos.sinyal => const GayaPenanda('ik-sinyal', Symbols.signal_cellular_alt, Color(0xFF00897B), 'Ada sinyal HP'),
  JenisPos.bahaya => const GayaPenanda('ik-bahaya', Symbols.warning, AppColors.red, 'Rawan / bahaya'),
  JenisPos.pemandangan => const GayaPenanda(
    'ik-pemandangan',
    Symbols.photo_camera,
    AppColors.trailB,
    'Spot pemandangan',
  ),
  JenisPos.sumberAir => const GayaPenanda('ik-air', Symbols.water_drop, AppColors.water, 'Mata air'),
  JenisPos.persimpangan => const GayaPenanda('ik-simpang', Symbols.alt_route, AppColors.orange, 'Persimpangan'),
  JenisPos.titikTemu => const GayaPenanda('ik-temu', Symbols.hub, AppColors.orangeInk, 'Titik temu jalur'),
  JenisPos.puncak => const GayaPenanda('ik-puncak', Symbols.flag, AppColors.summit, 'Puncak'),
};

/// Penanda titik pribadi (layar 11), dari nama [KategoriTitik].
GayaPenanda gayaWaypoint(String kategori) {
  final k = KategoriTitik.dariNama(kategori);
  return switch (k) {
    KategoriTitik.pos => GayaPenanda('wp-${k.name}', Symbols.flag_circle, AppColors.navy, k.label, pin: true),
    KategoriTitik.basecamp => GayaPenanda('wp-${k.name}', Symbols.cabin, AppColors.green, k.label, pin: true),
    KategoriTitik.shelter => GayaPenanda('wp-${k.name}', Symbols.cottage, const Color(0xFF5D6D7E), k.label, pin: true),
    KategoriTitik.persimpangan => GayaPenanda('wp-${k.name}', Symbols.alt_route, AppColors.orange, k.label, pin: true),
    KategoriTitik.sinyal => GayaPenanda(
      'wp-${k.name}',
      Symbols.signal_cellular_alt,
      const Color(0xFF00897B),
      k.label,
      pin: true,
    ),
    KategoriTitik.puncak => GayaPenanda('wp-${k.name}', Symbols.flag, AppColors.summit, k.label, pin: true),
    KategoriTitik.sumberAir => GayaPenanda('wp-${k.name}', Symbols.water_drop, AppColors.water, k.label, pin: true),
    KategoriTitik.tenda => GayaPenanda('wp-${k.name}', Symbols.camping, AppColors.earth, k.label, pin: true),
    KategoriTitik.bahaya => GayaPenanda('wp-${k.name}', Symbols.warning, AppColors.red, k.label, pin: true),
    KategoriTitik.foto => GayaPenanda('wp-${k.name}', Symbols.photo_camera, AppColors.trailB, k.label, pin: true),
    KategoriTitik.istirahat => GayaPenanda('wp-${k.name}', Symbols.chair, AppColors.orangeInk, k.label, pin: true),
  };
}

/// Semua gaya yang perlu didaftarkan ke style peta.
List<GayaPenanda> semuaGayaPenanda() => {
  for (final j in JenisPos.values)
    for (final kode in const ['A', 'B', 'C', 'D', 'E', 'F']) gayaPos(j, kode),
  for (final k in KategoriTitik.values) gayaWaypoint(k.name),
}.toList();

/// Ukuran logis penanda (dp). Pin sedikit lebih tinggi untuk ujung tetesnya.
Size ukuranPenanda(GayaPenanda g, double d) => g.pin ? Size(d, d * 1.3) : Size(d, d);

/// Melukis penanda dengan pusat lingkaran di [pusat] (diameter [d]).
void lukisPenanda(Canvas c, Offset pusat, GayaPenanda g, {double d = 30}) {
  final r = d / 2;
  final bentuk = Path();
  if (g.pin) {
    // Tetes: lingkaran + ujung lancip ke bawah.
    final ujung = pusat + Offset(0, r * 1.6);
    const sudut = 0.7;
    bentuk
      ..moveTo(ujung.dx, ujung.dy)
      ..lineTo(pusat.dx - r * math.sin(sudut), pusat.dy + r * math.cos(sudut))
      ..arcTo(Rect.fromCircle(center: pusat, radius: r), math.pi / 2 + sudut, 2 * math.pi - 2 * sudut, false)
      ..close();
  } else {
    bentuk.addOval(Rect.fromCircle(center: pusat, radius: r));
  }
  c.drawShadow(bentuk, Colors.black, 2, false);
  c.drawPath(bentuk, Paint()..color = Colors.white);
  final dalam = r - math.max(2, d * 0.09);
  c.drawCircle(pusat, dalam, Paint()..color = g.warna);

  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(g.ikon.codePoint),
      style: TextStyle(
        fontFamily: g.ikon.fontFamily,
        package: g.ikon.fontPackage,
        fontSize: dalam * 1.25,
        color: Colors.white,
        fontVariations: const [FontVariation('FILL', 1), FontVariation('wght', 500)],
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, pusat - Offset(tp.width / 2, tp.height / 2));
}

/// Merender penanda ke PNG untuk gaya peta (`addImage`).
Future<Uint8List> pngPenanda(GayaPenanda g, {double d = 30, double rasio = 3}) async {
  final ukuran = ukuranPenanda(g, d) + const Offset(4, 4); // ruang bayangan
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(rasio);
  lukisPenanda(c, Offset(ukuran.width / 2, d / 2 + 2), g, d: d);
  final img = await rec.endRecording().toImage((ukuran.width * rasio).ceil(), (ukuran.height * rasio).ceil());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

/// Penanda sebagai widget (legenda & daftar).
class IkonPenanda extends StatelessWidget {
  const IkonPenanda(this.gaya, {super.key, this.d = 28});

  final GayaPenanda gaya;
  final double d;

  @override
  Widget build(BuildContext context) {
    final u = ukuranPenanda(gaya, d);
    return CustomPaint(size: u, painter: _PelukisPenanda(gaya, d));
  }
}

class _PelukisPenanda extends CustomPainter {
  _PelukisPenanda(this.g, this.d);

  final GayaPenanda g;
  final double d;

  @override
  void paint(Canvas canvas, Size size) => lukisPenanda(canvas, Offset(size.width / 2, d / 2), g, d: d);

  @override
  bool shouldRepaint(_PelukisPenanda old) => old.g.id != g.id || old.d != d;
}
