import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/widgets/splash_logo.dart';

import 'helpers/test_app.dart' show loadAppFonts;

void main() {
  setUpAll(loadAppFonts);

  Future<void> pasang(WidgetTester tester, VoidCallback onSelesai) async {
    tester.view
      ..physicalSize = const Size(412, 915) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: SplashLogo(onSelesai: onSelesai)));
    await tester.runAsync(
      () => precacheImage(const AssetImage('assets/images/logo_mark.png'), tester.element(find.byType(SplashLogo))),
    );
  }

  testWidgets('Animasi pembuka selesai lalu memanggil onSelesai', (tester) async {
    var selesai = false;
    await pasang(tester, () => selesai = true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(selesai, isTrue);
  });

  testWidgets('Layar pembuka membuka ke aplikasi lewat lingkaran yang melebar, lalu hilang', (tester) async {
    tester.view
      ..physicalSize = const Size(412, 915) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: const SplashGerbang(
            child: Scaffold(
              backgroundColor: Color(0xFFF7F9FB),
              body: Center(child: Text('Isi aplikasi')),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(const AssetImage('assets/images/logo_mark.png'), tester.element(find.byType(SplashLogo))),
    );
    await tester.pump();
    // Maju per bingkai: logo selesai tergambar (±3,3 dtk), lalu ±0,55 dtk ke tengah proses membuka.
    for (var i = 0; i < 38; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SplashLogo), findsOneWidget);
    expect(find.byType(ClipPath), findsWidgets);
    await expectLater(find.byType(SplashGerbang), matchesGoldenFile('goldens/splash_e_membuka.png'));
    await tester.pumpAndSettle();
    expect(find.byType(SplashLogo), findsNothing, reason: 'layar pembuka dilepas setelah terbuka');
    expect(find.text('Isi aplikasi'), findsOneWidget);
  });

  testWidgets('Frame animasi pembuka', (tester) async {
    await pasang(tester, () {});
    await tester.pump();
    var t = 0;
    for (final (ms, nama) in [(350, 'a_garis'), (1000, 'b_garis_penuh'), (1750, 'c_huruf'), (2900, 'd_akhir')]) {
      await tester.pump(Duration(milliseconds: ms - t));
      t = ms;
      await expectLater(find.byType(SplashLogo), matchesGoldenFile('goldens/splash_$nama.png'));
    }
  }, tags: ['screenshot']);
}
