import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_terazi/ayar.dart';
import 'package:lifeos_terazi/fis.dart';
import 'package:lifeos_terazi/main.dart';
import 'package:lifeos_terazi/metin.dart';
import 'package:lifeos_terazi/tartim.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sahte_usb.dart';

/// Ekranların görüntüsü build/ekran'a yazılır; taşma olursa test kendiliğinden düşer.
Future<void> cek(WidgetTester w, String ad) async {
  for (var i = 0; i < 4; i++) {
    await w.pump(const Duration(milliseconds: 150)); // canlandırmalar bitsin
  }
  await w.runAsync(() async {
      final g = await (w.renderObject(find.byType(RepaintBoundary).first) as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
      final b = await g.toByteData(format: ui.ImageByteFormat.png);
      (File('build/ekran/$ad.png')..createSync(recursive: true)).writeAsBytesSync(b!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    final f = FontLoader('Inter')..addFont(rootBundle.load('fonts/InterVariable.ttf'));
    await f.load();
  });
  setUp(() => dilSabit = true);

  Future<SahteUsb> ac(WidgetTester w, Size boy, {bool gece = true, SahteUsb? usb, Map<String, Object> ayar = const {}}) async {
    w.view.devicePixelRatio = 1;
    w.view.physicalSize = boy;
    w.view.padding = const FakeViewPadding(top: 28, bottom: 18);
    w.platformDispatcher.platformBrightnessTestValue = gece ? Brightness.dark : Brightness.light;
    addTearDown(w.view.reset);
    addTearDown(w.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues(ayar);
    final u = usb ?? SahteUsb();
    final p = await SharedPreferences.getInstance();
    await w.pumpWidget(RepaintBoundary(child: Uygulama(u, Ayar(p))));
    await w.pump(const Duration(milliseconds: 400));
    return u;
  }

  Future<void> tartilar(WidgetTester w, SahteUsb u) async {
    for (final (kg, f) in [('3.055', '19,9'), ('0.840', '79,9'), ('12.365', '1210'), ('2.410', '34,9'), ('1.235', '45,9')]) {
      u.tarti('0.000');
      await w.pump(const Duration(milliseconds: 50));
      for (final t in f.split('')) {
        await w.tap(find.byKey(Key('tus$t')));
        await w.pump(const Duration(milliseconds: 60));
      }
      u.tarti(kg);
      await w.pump(const Duration(milliseconds: 600));
    }
    await w.tap(find.byKey(const Key('tart')));
    await w.pump(const Duration(milliseconds: 500));
    expect(find.text('56,69 ₺', findRichText: true), findsWidgets);
  }

  Future<void> son(WidgetTester w) async => w.pumpWidget(const SizedBox());

  for (final (ad, boy) in const [('dis', Size(360, 840)), ('ic', Size(802, 890)), ('yatay', Size(890, 802)), ('tablet', Size(1280, 800)), ('bolunmus', Size(400, 430)), ('dis_yatay', Size(840, 360))]) {
    testWidgets('ekran $ad', (w) async {
      final u = await ac(w, boy, gece: ad != 'yatay');
      if (boy.height > 700) {
        await tartilar(w, u);
        final tus = w.getSize(find.byKey(const Key('tus5')));
        debugPrint('$ad tuş $tus');
        expect(tus.height, greaterThanOrEqualTo(46)); // parmağa göre
        expect(tus.height / tus.width, lessThan(1.15)); // dar ve uzun değil
      } else {
        u.tarti('12.345');
        await w.pump(const Duration(milliseconds: 600));
      }
      await cek(w, '$ad-tartim');
      if (boy.width < 600) {
        await w.tap(find.byKey(const Key('sekme1')));
        await w.pump(const Duration(milliseconds: 400));
        await w.pump(const Duration(milliseconds: 400));
        await cek(w, '$ad-liste');
      }
      await w.tap(find.byKey(const Key('sekme2')));
      await w.pump(const Duration(milliseconds: 400));
      await w.pump(const Duration(milliseconds: 400));
      await cek(w, '$ad-ayar');
      await son(w);
    });
  }

  testWidgets('sorunlar, boş liste ve küçük pencere', (w) async {
    var u = await ac(w, const Size(360, 840), usb: SahteUsb(izin: false));
    expect(find.text('İzin ver'), findsOneWidget);
    await cek(w, 'izin');
    await son(w);
    u = await ac(w, const Size(802, 890), usb: SahteUsb(takili: false));
    expect(find.text('Terazi bulunamadı'), findsOneWidget);
    await cek(w, 'yok');
    await son(w);
    u = await ac(w, const Size(802, 890), gece: false);
    await cek(w, 'bos');
    u.tarti('1.235');
    u.soyle({'olay': 'kucuk', 'acik': true});
    w.view.physicalSize = const Size(200, 100);
    w.view.padding = FakeViewPadding.zero;
    await w.pump(const Duration(milliseconds: 400));
    await cek(w, 'kucuk');
    await son(w);
  });

  testWidgets('sayı tuşları kapalı: fiyat klavyeyle yazılır, ürün gidince silinir', (w) async {
    final u = await ac(w, const Size(360, 840), ayar: {'tuslar': false});
    expect(find.byKey(const Key('tus7')), findsNothing);
    u.tarti('2.000');
    await w.enterText(find.byType(TextField), '12,5');
    await w.pump(const Duration(milliseconds: 600));
    expect(find.text('25,00 ₺', findRichText: true), findsOneWidget);
    u.tarti('0.000');
    await w.pump(const Duration(milliseconds: 300));
    expect(w.widget<TextField>(find.byType(TextField)).controller!.text, '');
    await son(w);
  });

  testWidgets('fiş', (w) async {
    await w.runAsync(() async {
      final l = [for (var i = 0; i < 200; i++) Satir(i, '1.235', 'kg', i == 3, '16:42', i == 2 ? 0 : 4590)];
      for (final (en, n) in [(58, 5), (80, 5), (80, 200)]) {
        final b = await fisPdf(l.take(n).toList(), 'Şükrü Öz Manav İğde', en, zaman: DateTime(2026, 12, 26, 16, 42));
        (File('build/ekran/fis$en-$n.pdf')..createSync(recursive: true)).writeAsBytesSync(b);
      }
    });
  });
}
