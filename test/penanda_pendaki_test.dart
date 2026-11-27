import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';
import 'package:ropreny_maps/features/peta/map/penanda_pendaki.dart';

/// Baris atas: berputar 360° (berdiri) tiap 45°. Baris bawah: menghadap 135° dengan 8 bingkai langkah.
class _Lembar extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    c.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEDEBE6));
    for (var i = 0; i < 8; i++) {
      final x = 50 + i * 88.0;
      if (i == 0) {
        c.save();
        c.translate(x - 54, 160 - 54);
        lukisArahSaya(c, const Size(108, 108));
        c.restore();
      }
      lukisPendaki(c, Offset(x, 160), arah: i * 45.0, skala: 1.7);
      lukisPendaki(c, Offset(x, 340), arah: 135, bingkai: i, skala: 1.7);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

void main() {
  testWidgets('Penanda pendaki 3D: berputar 360° & 8 bingkai langkah', (tester) async {
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          child: CustomPaint(size: const Size(720, 370), painter: _Lembar()),
        ),
      ),
    );
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/21_penanda_pendaki.png'));
  });

  testWidgets('PNG penanda bisa dibuat untuk gaya peta', (tester) async {
    final hasil = await tester.runAsync(
      () async => [
        for (var i = bingkaiBerdiri; i < jumlahBingkaiPendaki; i++) await pngPendaki(i + 1, i, rasio: 2),
        await pngArahSaya(rasio: 2),
      ],
    );
    expect(hasil, everyElement(isNotEmpty));
    expect(idPendaki(3, 2), 'pendaki-3-2');
    expect(idPendaki(0, bingkaiBerdiri), 'pendaki-0-diri');
  });

  test('Indeks arah: tiap 15°, berputar penuh', () {
    expect(indeksArahPendaki(0), 0);
    expect(indeksArahPendaki(14), 1);
    expect(indeksArahPendaki(90), 6);
    expect(indeksArahPendaki(355), 0);
    expect(indeksArahPendaki(-90), 18);
  });

  test('Garis jejak langsung: ekor ke posisi terkini hanya saat merekam', () {
    const a = LatLon(-5.3, 119.9), b = LatLon(-5.3001, 119.9);
    expect(garisJejakLangsung(const [a], b, merekam: true), [a, b]);
    expect(garisJejakLangsung(const [a], b, merekam: false), [a]);
    expect(garisJejakLangsung(const [], b, merekam: true), isEmpty);
  });
}
