import 'package:flutter/material.dart';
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
