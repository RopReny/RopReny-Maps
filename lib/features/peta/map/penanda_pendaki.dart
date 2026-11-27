import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Penanda posisi "saya" di peta: pendaki bertopi rimba yang memanggul tas carrier.
///
/// Pendaki dibangun sebagai model 3D sederhana (bola, tungkai berbentuk kapsul, tas berbentuk balok,
/// topi berbentuk piringan + silinder), diputar sesuai arah hadap, diproyeksikan dari kamera yang
/// sedikit dari atas, lalu dilukis urut kedalaman dengan pencahayaan. Jadi pendaki bisa menghadap
/// ke segala arah (360°): dari belakang tampak tas carrier, dari depan tampak wajah.

/// Jumlah bingkai satu siklus langkah, plus satu pose berdiri ([bingkaiBerdiri]).
const jumlahBingkaiPendaki = 8;

/// Pose berdiri diam (bukan bagian siklus langkah).
const bingkaiBerdiri = -1;

/// Jumlah arah hadap yang dirender untuk peta (tiap 15°). Perputaran di antaranya dihaluskan.
const jumlahArahPendaki = 24;

/// Ukuran gambar (logis). Kaki pendaki (= titik lokasi) tepat di tengah gambar.
const ukuranGambarPendaki = Size(52, 108);

/// Indeks arah (0..23) terdekat untuk sudut [derajat] relatif layar (0 = menghadap ke atas layar).
int indeksArahPendaki(double derajat) =>
    ((derajat % 360 + 360) % 360 / (360 / jumlahArahPendaki)).round() % jumlahArahPendaki;

/// Nama gambar di gaya peta untuk arah [arah] (indeks 0..23) & bingkai [bingkai].
String idPendaki(int arah, int bingkai) => 'pendaki-$arah-${bingkai < 0 ? 'diri' : bingkai}';

const idArahSaya = 'arah-saya';

const _tinta = Color(0xFF1B1B1F);
const _kulit = Color(0xFFF1C27D);
const _jaket = Color(0xFFFF8F00);
const _lengan = Color(0xFFF57C00);
const _tas = Color(0xFF34548A);
const _tutupTas = Color(0xFF263F6A);
const _matras = Color(0xFF7CB342);
const _celana = Color(0xFF5D5A55);
const _sepatu = Color(0xFF4E342E);
const _topi = Color(0xFFB59A62);
const _pitaTopi = Color(0xFF6F5B33);
const _tongkat = Color(0xFF90A4AE);
const _biru = Color(0xFF1E88E5);

/// Sudut kamera dari atas (30°): cukup tegak agar tubuh terbaca, cukup miring agar topi & tas tampak.
const _cosP = 0.866, _sinP = 0.5;

class _V {
  const _V(this.x, this.y, this.z);
  final double x, y, z;
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator *(double k) => _V(x * k, y * k, z * k);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
}

/// Cahaya dari kiri-atas-depan layar (ternormalisasi).
const _cahaya = _V(-0.48, 0.78, -0.4);

/// Arah ke penonton (ke atas & ke "selatan" layar), untuk membuang sisi balok yang membelakangi.
const _kePenonton = _V(0, _sinP, -_cosP);

Color _redup(Color c, double terang) {
  final k = terang.clamp(0.0, 1.25);
  int ch(double v) => (v * 255 * k).round().clamp(0, 255);
  return Color.fromARGB(255, ch(c.r), ch(c.g), ch(c.b));
}

/// Satu bagian tubuh yang siap dilukis, diurutkan menurut [kedalaman] (besar = jauh = duluan).
class _Bagian {
  _Bagian(this.kedalaman, this.lukis);
  final double kedalaman;
  final void Function(Canvas c) lukis;
}

class _Model {
  _Model(double derajat) : _sin = math.sin(derajat * math.pi / 180), _cos = math.cos(derajat * math.pi / 180);

  final double _sin, _cos;
  final bagian = <_Bagian>[];

  /// Lokal (x kanan, y atas, z depan pendaki) → dunia (x timur/kanan layar, y atas, z utara/atas layar).
  _V dunia(_V l) => _V(l.x * _cos + l.z * _sin, l.y, -l.x * _sin + l.z * _cos);

  Offset layar(_V w) => Offset(w.x, -w.y * _cosP - w.z * _sinP);

  double dalam(_V w) => w.z * _cosP - w.y * _sinP;

  final _garis = Paint()
    ..color = _tinta.withValues(alpha: 0.55)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9
    ..strokeJoin = StrokeJoin.round;

  void bola(_V pusatLokal, double r, Color warna, {double bias = 0, bool garis = true}) {
    final w = dunia(pusatLokal);
    final p = layar(w);
    bagian.add(
      _Bagian(dalam(w) + bias, (c) {
        c.drawCircle(
          p,
          r,
          Paint()
            ..shader = ui.Gradient.radial(
              p + Offset(-r * 0.4, -r * 0.45),
              r * 1.5,
              [_redup(warna, 1.25), warna, _redup(warna, 0.6)],
              [0, 0.45, 1],
            ),
        );
        if (garis) c.drawCircle(p, r, _garis);
      }),
    );
  }

  /// Tungkai/kapsul dari [a] ke [b] (lokal) dengan jari-jari [r].
  void kapsul(_V a, _V b, double r, Color warna, {double bias = 0}) {
    final wa = dunia(a), wb = dunia(b);
    final pa = layar(wa), pb = layar(wb);
    final d = pb - pa;
    var n = d.distance < 0.01 ? const Offset(1, 0) : Offset(-d.dy, d.dx) / d.distance;
    if (n.dx + n.dy > 0) n = -n; // sisi terang menghadap kiri-atas
    final tengah = (pa + pb) / 2;
    bagian.add(
      _Bagian((dalam(wa) + dalam(wb)) / 2 + bias, (c) {
        c.drawLine(
          pa,
          pb,
          Paint()
            ..color = _tinta.withValues(alpha: 0.55)
            ..strokeWidth = r * 2 + 1.8
            ..strokeCap = StrokeCap.round,
        );
        c.drawLine(
          pa,
          pb,
          Paint()
            ..strokeWidth = r * 2
            ..strokeCap = StrokeCap.round
            ..shader = ui.Gradient.linear(
              tengah + n * r,
              tengah - n * r,
              [_redup(warna, 1.2), warna, _redup(warna, 0.62)],
              [0, 0.4, 1],
            ),
        );
      }),
    );
  }

  /// Balok (tas) berpusat di [pusat] dengan setengah ukuran [s] (lokal); sisi diterangi menurut normalnya.
  void balok(_V pusat, _V s, Color warna, {double bias = 0}) {
    final sudut = [
      for (final dx in [-1, 1])
        for (final dy in [-1, 1])
          for (final dz in [-1, 1]) dunia(pusat + _V(s.x * dx, s.y * dy, s.z * dz)),
    ];
    int i(int dx, int dy, int dz) => (dx > 0 ? 4 : 0) + (dy > 0 ? 2 : 0) + (dz > 0 ? 1 : 0);
    // Tiap sisi: normal lokal + 4 sudut berurutan.
    final sisi = <(_V, List<int>)>[
      (const _V(1, 0, 0), [i(1, -1, -1), i(1, 1, -1), i(1, 1, 1), i(1, -1, 1)]),
      (const _V(-1, 0, 0), [i(-1, -1, -1), i(-1, -1, 1), i(-1, 1, 1), i(-1, 1, -1)]),
      (const _V(0, 1, 0), [i(-1, 1, -1), i(-1, 1, 1), i(1, 1, 1), i(1, 1, -1)]),
      (const _V(0, -1, 0), [i(-1, -1, -1), i(1, -1, -1), i(1, -1, 1), i(-1, -1, 1)]),
      (const _V(0, 0, 1), [i(-1, -1, 1), i(1, -1, 1), i(1, 1, 1), i(-1, 1, 1)]),
      (const _V(0, 0, -1), [i(-1, -1, -1), i(-1, 1, -1), i(1, 1, -1), i(1, -1, -1)]),
    ];
    final tampak = <(Path, Color)>[];
    for (final (nLokal, idx) in sisi) {
      final n = dunia(nLokal);
      if (n.dot(_kePenonton) <= 0.02) continue;
      final terang = 0.62 + 0.5 * math.max(0, n.dot(_cahaya));
      final path = Path()..addPolygon([for (final k in idx) layar(sudut[k])], true);
      tampak.add((path, _redup(warna, terang)));
    }
    bagian.add(
      _Bagian(dalam(dunia(pusat)) + bias, (c) {
        for (final (path, w) in tampak) {
          c.drawPath(path, Paint()..color = w);
          c.drawPath(path, _garis);
        }
      }),
    );
  }

  /// Piringan mendatar (lidah topi) + mahkota silinder di atasnya.
  void topi(_V pusatLokal, {required double rLidah, required double rMahkota, required double tinggi}) {
    final w = dunia(pusatLokal);
    final p = layar(w);
    final atas = p - Offset(0, tinggi * _cosP);
    bagian.add(
      _Bagian(dalam(w) - 3, (c) {
        final lidah = Rect.fromCenter(center: p, width: rLidah * 2, height: rLidah * 2 * _sinP);
        c.drawOval(lidah.shift(const Offset(0.5, 1.2)), Paint()..color = Colors.black.withValues(alpha: 0.18));
        c.drawOval(
          lidah,
          Paint()
            ..shader = ui.Gradient.linear(lidah.topLeft, lidah.bottomRight, [_redup(_topi, 1.15), _redup(_topi, 0.7)]),
        );
        c.drawOval(lidah, _garis);
        final bawah = Rect.fromCenter(
          center: p - const Offset(0, 0.6),
          width: rMahkota * 2,
          height: rMahkota * 2 * _sinP,
        );
        final atasR = Rect.fromCenter(center: atas, width: rMahkota * 1.8, height: rMahkota * 1.8 * _sinP);
        final badan = Path()
          ..moveTo(bawah.left, bawah.center.dy)
          ..arcTo(bawah, math.pi, -math.pi, false)
          ..lineTo(atasR.right, atasR.center.dy)
          ..arcTo(atasR, 0, -math.pi, false)
          ..close();
        c.drawPath(
          badan,
          Paint()
            ..shader = ui.Gradient.linear(
              bawah.centerLeft,
              bawah.centerRight,
              [_redup(_topi, 1.2), _topi, _redup(_topi, 0.65)],
              [0, 0.4, 1],
            ),
        );
        // Pita topi.
        c.drawArc(
          bawah.shift(const Offset(0, -1.3)),
          0,
          math.pi,
          false,
          Paint()
            ..color = _pitaTopi
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        c.drawOval(atasR, Paint()..color = _redup(_topi, 1.18));
        c.drawPath(badan, _garis);
        c.drawOval(atasR, _garis);
      }),
    );
  }

  void lukis(Canvas c) {
    bagian.sort((a, b) => b.kedalaman.compareTo(a.kedalaman));
    for (final b in bagian) {
      b.lukis(c);
    }
  }
}

/// Melukis pendaki dengan kaki tepat di [kaki] (= titik lokasi), menghadap [arah] derajat
/// relatif layar (0 = ke atas layar / membelakangi penonton, 90 = ke kanan, 180 = ke penonton).
/// [bingkai] 0..7 = fase langkah, [bingkaiBerdiri] = diam.
void lukisPendaki(Canvas c, Offset kaki, {double arah = 90, int bingkai = bingkaiBerdiri, double skala = 1}) {
  final berdiri = bingkai < 0;
  final fase = berdiri ? 0.0 : bingkai / jumlahBingkaiPendaki * 2 * math.pi;
  final ayun = math.sin(fase);
  final b = berdiri ? 0.0 : (1 - ayun.abs()) * 1.3; // tubuh naik saat kaki rapat
  final angkatKiri = berdiri ? 0.0 : math.max(0.0, -math.cos(fase)) * 1.6; // kaki yang diayun terangkat
  final angkatKanan = berdiri ? 0.0 : math.max(0.0, math.cos(fase)) * 1.6;

  c.save();
  c.translate(kaki.dx, kaki.dy);
  c.scale(skala);

  // Bayangan di tanah (mengecil sedikit saat tubuh terangkat).
  c.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 26 - b * 2, height: 11 - b),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );

  final m = _Model(arah);
  final langkah = ayun * 5.5;

  // Kaki + sepatu (kiri melangkah maju saat ayun > 0, kanan sebaliknya).
  for (final (sisi, maju, angkat) in [(-1.0, langkah, angkatKiri), (1.0, -langkah, angkatKanan)]) {
    final x = sisi * 2.6;
    m.kapsul(_V(x, 16 + b, 0), _V(x, 2.6 + angkat, maju), 2.4, _celana);
    m.bola(_V(x, 1.6 + angkat, maju + 1.1), 2.3, _sepatu, bias: -0.2);
  }

  // Badan berjaket & tali bahu tas di dada.
  m.kapsul(_V(0, 19 + b, 0), _V(0, 29 + b, 0), 5.2, _jaket);
  for (final sisi in [-1.0, 1.0]) {
    m.kapsul(_V(sisi * 3, 31 + b, 3.2), _V(sisi * 2.6, 21 + b, 4.6), 0.75, _tutupTas, bias: -0.5);
  }

  // Lengan berayun berlawanan dengan kaki; tangan kanan memegang tongkat trekking.
  for (final (sisi, maju) in [(-1.0, -langkah * 0.8), (1.0, langkah * 0.8)]) {
    final bahu = _V(sisi * 6.2, 29.5 + b, 0);
    final tangan = _V(sisi * 7, 20.5 + b, maju);
    m.kapsul(bahu, tangan, 1.9, _lengan);
    m.bola(tangan, 1.6, _kulit, bias: -0.3, garis: false);
    if (sisi > 0) m.kapsul(tangan + const _V(0, 1.5, 0), _V(8, 0.6, maju + 3.5), 0.55, _tongkat, bias: -0.1);
  }

  // Tas carrier di punggung: badan tas, tutup atas, kantong depan, matras gulung melintang.
  // (Puncak tas sedikit di bawah topi agar topi tetap terlihat dari belakang.)
  m.balok(_V(0, 26.5 + b, -6.4), const _V(6, 10.5, 3.6), _tas);
  m.balok(_V(0, 38.5 + b, -6.2), const _V(6.3, 1.5, 3.9), _tutupTas, bias: -0.2);
  m.balok(_V(0, 21 + b, -10.4), const _V(4.2, 4.5, 0.9), _tutupTas, bias: -0.3);
  m.kapsul(_V(-5.6, 42.3 + b, -6.2), _V(5.6, 42.3 + b, -6.2), 2.9, _matras);

  // Kepala & mata (hanya tampak bila menghadap penonton/samping, tertutup kepala bila membelakangi).
  m.bola(_V(0, 36.5 + b, 0.5), 5.2, _kulit);
  for (final sisi in [-1.0, 1.0]) {
    m.bola(_V(sisi * 1.9, 37 + b, 5.2), 0.75, _tinta, garis: false, bias: -0.1);
  }
  m.topi(_V(0, 40.6 + b, 0.3), rLidah: 9, rMahkota: 4.8, tinggi: 4);

  m.lukis(c);
  c.restore();
}

/// Kerucut arah hadap (diputar peta sesuai kompas), dilukis di tengah [ukuran].
void lukisArahSaya(Canvas c, Size ukuran) {
  final p = ukuran.center(Offset.zero);
  const r = 50.0, sudut = 0.5; // ±29°
  final path = Path()
    ..moveTo(p.dx, p.dy)
    ..lineTo(p.dx + r * math.sin(-sudut), p.dy - r * math.cos(sudut))
    ..arcTo(Rect.fromCircle(center: p, radius: r), -math.pi / 2 - sudut, 2 * sudut, false)
    ..close();
  c.drawPath(
    path,
    Paint()..shader = ui.Gradient.radial(p, r, [_biru.withValues(alpha: 0.55), _biru.withValues(alpha: 0)]),
  );
}

Future<Uint8List> _png(Size ukuran, double rasio, void Function(Canvas c) lukis) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(rasio);
  lukis(c);
  final img = await rec.endRecording().toImage((ukuran.width * rasio).ceil(), (ukuran.height * rasio).ceil());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

/// PNG satu bingkai pendaki pada arah indeks [arah] (0..23) untuk gaya peta (`addImage`).
Future<Uint8List> pngPendaki(int arah, int bingkai, {double rasio = 3}) => _png(
  ukuranGambarPendaki,
  rasio,
  (c) =>
      lukisPendaki(c, ukuranGambarPendaki.center(Offset.zero), arah: arah * 360 / jumlahArahPendaki, bingkai: bingkai),
);

Future<Uint8List> pngArahSaya({double rasio = 3}) =>
    _png(const Size(108, 108), rasio, (c) => lukisArahSaya(c, const Size(108, 108)));

/// Pendaki sebagai widget beranimasi (pratinjau): berjalan bila [jalan], berputar bila [putar].
class IkonPendaki extends StatefulWidget {
  const IkonPendaki({super.key, this.jalan = true, this.putar = false, this.arah = 135, this.skala = 1});

  final bool jalan;
  final bool putar;
  final double arah;
  final double skala;

  @override
  State<IkonPendaki> createState() => _IkonPendakiState();
}

class _IkonPendakiState extends State<IkonPendaki> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker((e) => setState(() => _waktu = e))..start();
  Duration _waktu = Duration.zero;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detik = _waktu.inMicroseconds / 1e6;
    final bingkai = widget.jalan ? (detik * 1.6 * jumlahBingkaiPendaki).floor() % jumlahBingkaiPendaki : bingkaiBerdiri;
    final arah = widget.putar ? widget.arah + detik * 60 : widget.arah;
    final u = Size(ukuranGambarPendaki.width * widget.skala, ukuranGambarPendaki.height / 2 * widget.skala + 8);
    return CustomPaint(size: u, painter: _PelukisPendaki(bingkai, arah, widget.skala));
  }
}

class _PelukisPendaki extends CustomPainter {
  _PelukisPendaki(this.bingkai, this.arah, this.skala);

  final int bingkai;
  final double arah;
  final double skala;

  @override
  void paint(Canvas canvas, Size size) =>
      lukisPendaki(canvas, Offset(size.width / 2, size.height - 8), arah: arah, bingkai: bingkai, skala: skala);

  @override
  bool shouldRepaint(_PelukisPendaki old) => old.bingkai != bingkai || old.arah != arah || old.skala != skala;
}
