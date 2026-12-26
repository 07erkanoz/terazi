import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_terazi/cekirdek/model.dart';
import 'package:lifeos_terazi/cekirdek/paket.dart';
import 'package:lifeos_terazi/cekirdek/satir.dart';

import 'sahte_usb.dart';

/// Gerçek EKO+ LED SRP'nin bir "W"ye yanıtı.
const gercek = 'I          0B9\r\n+   0.005kg 70\r\nt       0kg 76\r\n\r\n\x00\r\n\x00\r\n\x00';

Agirlik? tem(String s) => switch (temCoz(s.codeUnits)) { AgirlikPaketi(:final a) => a, _ => null };
String? satir(String s) => switch (satirCoz(s.codeUnits)) { (AgirlikPaketi(:final a), _) => '$a', _ => null };

void main() {
  test('gerçek yanıt, bayt bayt ve ortasından', () {
    final g = TemAkis().ekle(gercek.codeUnits);
    expect(g.length, 3);
    expect((g[1] as AgirlikPaketi).a, const Agirlik('0.005', 'kg', dengede: true, net: false));
    final s = TemAkis();
    expect(gercek.codeUnits.skip(5).expand((b) => s.ekle([b])).length, 2);
  });

  test('bozuk paket ağırlık değildir', () {
    for (var i = 0; i < 14; i++) {
      final p = [...'+   0.005kg 70\r\n'.codeUnits];
      p[i] ^= 1;
      expect(temCoz(p), isNull, reason: '$i');
    }
    expect(TemAkis().ekle(List.filled(4096, 0xff)), isEmpty);
  });

  test('durumlar ve eski düzen', () {
    expect('${tem(SahteUsb.paket('-   1.250kgN'))}', '-1.250 kg dengede net');
    expect('${tem(SahteUsb.paket('   12.340kg '))}', '12.340 kg');
    expect(tem(SahteUsb.paket('-   0.000kg '))!.deger, '0.000');
    expect(tem(SahteUsb.paket('+     250 g '))!.birim, 'g');
    expect(tem(SahteUsb.paket('+  -------- ')), isNull);
    final p = [...'+   2.500kg N'.codeUnits];
    p.addAll([p.reduce((a, b) => a + b) & 0xff, 13, 10]);
    expect('${(temCoz(p) as AgirlikPaketi).a}', '2.500 kg dengede net');
  });

  test('yazı satırları', () {
    expect(satir('ST,GS,+  1.235kg'), '1.235 kg dengede');
    expect(satir('US,NT,-  0.250kg'), '-0.250 kg net');
    expect(satir('ST,+00123.4  g'), '00123.4 g dengede');
    expect(satir('S S      1.235 kg'), '1.235 kg dengede');
    expect(satir('S D      1.235 kg'), '1.235 kg');
    expect(satir('?   1,235 kg'), '1.235 kg');
    expect(satir('12.5 LB'), '12.5 lb');
    for (final s in ['', 'OL,GS,+ 99.999kg', 'OL', '12.50 TL', '1.235', 'ADET 12 kg', 'PRICE 1.235 kg', '1.2.3 kg', '1.235 kg 12.50', 'kg',
        '- kg', 'ST,GS,+  -.kg', '1.235 kgx', '12:30 kg', '1. kg', 'TR,  0.100kg']) {
      expect(satir(s), isNull, reason: s);
    }
  });

  test('satır akışı: ilk yarım satır atılır, aynı kalınca dengede, eşlik biti', () {
    final s = SatirAkis();
    expect(s.ekle('.235 kg\r\n'.codeUnits), isEmpty);
    final g = [for (var i = 0; i < 4; i++) ...s.ekle(' 11.235 kg\r\n'.codeUnits)];
    expect([for (final p in g) (p as AgirlikPaketi).a.dengede], [false, false, true, true]);
    int bir(int b) => b.toRadixString(2).replaceAll('0', '').length;
    expect(s.ekle([for (final b in 'ST,GS,+ 2.500kg\r\n'.codeUnits) bir(b).isOdd ? b | 0x80 : b]).length, 1);
  });

  test('model gönderdiği veriden tanınır; yalnız W istenir', () {
    final o = Okuyucu(modeller[0], otomatik: true);
    expect(o.ekle('5kg\r\n'.codeUnits), isEmpty);
    expect(o.ekle('ST,GS,+ 2.500kg\r\n'.codeUnits).length, 1);
    expect(o.model.id, 'surekli');
    expect(Okuyucu(modeller[0], otomatik: false).ekle('\r\nST,GS,+ 2.500kg\r\n'.codeUnits), isEmpty);
    expect(modeller.map((m) => m.istek), ['W\r\n', null]);
    expect(cipler.every((c) => modelBul(c.$3) != null), isTrue);
  });

  test('tek terazi kendiliğinden seçilir', () {
    Aday a(String y, String? m, [bool kesin = false]) => Aday(yol: y, ad: y, kimlik: y, izin: true, model: modelBul(m), kesin: kesin);
    final kendi = a('kendi', 'tem', true), ftdi = a('ftdi', 'tem'), ch = a('ch340', 'surekli'), baska = a('baska', null);
    String s(List<Aday> p, [String? m]) {
      final (x, h) = sec(p, model: modelBul(m));
      return x == null ? h! : '${x.aday.yol} ${x.model.id}';
    }

    expect(s([kendi, ftdi, ch, baska]), 'kendi tem');
    expect(s([ch, baska]), 'ch340 surekli');
    expect(s([ftdi, ch]), 'cok');
    expect(s([kendi, a('iki', 'tem', true)]), 'cok');
    expect(s([baska]), 'yok');
    expect(s([]), 'yok');
    expect(s([baska], 'surekli'), 'baska surekli');
    expect(s([kendi, ch], 'surekli'), 'ch340 surekli');
    expect(s([ch], 'tem'), 'yok');
  });
}
