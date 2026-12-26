import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_terazi/ayar.dart';
import 'package:lifeos_terazi/metin.dart';
import 'package:lifeos_terazi/tartim.dart';
import 'package:lifeos_terazi/terazi.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sahte_usb.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences p;
  setUp(() async {
    dilSabit = true;
    SharedPreferences.setMockInitialValues({});
    p = await SharedPreferences.getInstance();
    await p.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  });

  void dene(String ad, void Function(FakeAsync z, SahteUsb u, Terazi t, Tartim s) is_, {SahteUsb Function()? usb}) => test(ad, () => fakeAsync((z) {
        final u = usb?.call() ?? SahteUsb();
        final t = Terazi(u, Ayar(p));
        final s = Tartim(t);
        z.elapse(const Duration(milliseconds: 10));
        is_(z, u, t, s);
        s.dispose();
        t.dispose();
      }));
  void yazFiyat(Tartim s, String f) => f.split('').forEach(s.bas);
  const ms600 = Duration(milliseconds: 600);
  List<String> dok(Tartim s) => [for (final x in s.liste) '${x.deger} ${x.kurus} ${x.tutar}'];

  test('tutar', () {
    expect(bedel(1.005, 100), 101);
    expect(bedel(1.235, 4590), 5669);
    expect(bedel(-1, 100), 0);
    expect(paraYaz(105669), '1.056,69 ₺');
    expect(kilo('250', 'g'), 0.25);
  });

  dene('istek: Tart bir kez W gönderir, listeye girer; başka ağırlık fiyatı siler', (z, u, t, s) {
    expect(t.durum, 'hazir');
    u.yanit = 'I          0B9\r\n${SahteUsb.agirlik('1.235')}t       0kg 76\r\n';
    t.tart();
    t.tart();
    expect(t.bekliyor, isTrue);
    z.elapse(const Duration(seconds: 1));
    expect(u.yazilan, ['W\r\n']);
    expect((t.agirlik, t.dengede, t.surekli), ('1.235', true, false));
    yazFiyat(s, '45,90');
    expect((s.tutar, s.toplam), (5669, 5669));
    expect(dok(s), ['1.235 4590 5669']);
    t.tart(); // aynı ürün: satır yenilenir
    z.elapse(const Duration(seconds: 1));
    expect(s.liste.length, 1);
    u.yanit = SahteUsb.agirlik('2.000');
    t.tart();
    z.elapse(const Duration(seconds: 1));
    expect(s.fiyat, '');
    expect(dok(s), ['2.000 0 0', '1.235 4590 5669']);
  });

  dene('sessiz ve anlaşılmayan terazi; yanıt gelince düzelir', (z, u, t, s) {
    t.tart();
    z.elapse(const Duration(seconds: 3));
    expect((t.durum, t.bekliyor), ('sessiz', false));
    u.yanit = 'çöp';
    t.tart();
    z.elapse(const Duration(seconds: 3));
    expect(t.durum, 'anlasilmadi');
    u.yanit = SahteUsb.agirlik('0.500');
    t.tart();
    z.elapse(const Duration(seconds: 3));
    expect((t.durum, t.agirlik), ('hazir', '0.500'));
  });

  dene('canlı: ürün kalkınca Tart olmadan listeye geçer, fiyat silinir', (z, u, t, s) {
    u.tarti('0.000');
    yazFiyat(s, '10');
    u.tarti('0.700', dengede: false);
    u.tarti('1.000');
    z.elapse(ms600);
    expect((t.surekli, s.tutar), (true, 1000));
    expect(s.liste, isEmpty);
    u.tarti('0.000', dengede: false);
    expect(dok(s), ['1.000 1000 1000']);
    expect(s.fiyat, '');
    yazFiyat(s, '5'); // sıradakini bekler
    u.tarti('0.000');
    expect(s.fiyat, '5');
    expect(u.yazilan, isEmpty);
  });

  dene('canlı: sıfıra inmeden her Tart yeni satır açar, eski satır değişmez', (z, u, t, s) {
    yazFiyat(s, '122');
    u.tarti('0.135');
    z.elapse(ms600);
    t.tart();
    u.tarti('0.160', dengede: false);
    u.tarti('0.190');
    z.elapse(const Duration(seconds: 1));
    expect(dok(s), ['0.135 12200 1647']); // Tart'a basılmadı
    yazFiyat(s, '200'); // 122'nin ucuna değil, yerine
    expect(s.fiyat, '200');
    expect(dok(s), ['0.135 12200 1647']);
    t.tart();
    t.tart(); // çift dokunuş
    expect(dok(s), ['0.190 20000 3800', '0.135 12200 1647']);
    expect(s.toplam, 5447);
    z.elapse(const Duration(seconds: 1));
    t.tart(); // bilerek yeniden
    expect(s.liste.length, 3);
    u.tarti('0.000');
    expect((s.liste.length, s.fiyat), (3, '')); // kalkınca bir daha eklenmez
  });

  dene('canlı: fiyatsız Tart, fiyat sonra yazılır; ikinci Tart satırı kapatır', (z, u, t, s) {
    u.tarti('1.000');
    t.tart();
    yazFiyat(s, '10');
    expect(dok(s), ['1.000 1000 1000']);
    z.elapse(const Duration(seconds: 1));
    t.tart();
    expect(dok(s), ['1.000 1000 1000']);
    yazFiyat(s, '20');
    expect(dok(s), ['1.000 1000 1000']);
    s.sil(s.liste.first);
    u.tarti('0.000');
    expect(s.liste, isEmpty); // silinen, ürün kalkınca geri gelmez
  });

  dene('canlı: Sıfırla satıra dokunmaz', (z, u, t, s) {
    yazFiyat(s, '10');
    u.tarti('1.000');
    t.tart();
    s.sifirla();
    yazFiyat(s, '20');
    expect(dok(s), ['1.000 1000 1000']);
  });

  dene('kablo çıkar: hata, ağırlık silinir, takılınca yeniden açılır', (z, u, t, s) {
    u.tarti('1.000');
    z.elapse(ms600);
    u.takili = [];
    u.soyle({'olay': 'koptu'});
    expect((t.durum, t.agirlik), ('port', ''));
    expect(s.liste.length, 1);
    z.elapse(const Duration(seconds: 2));
    expect(t.durum, 'yok');
    u.takili = [SahteUsb.terazi()];
    u.soyle({'olay': 'takildi'});
    z.flushMicrotasks();
    expect((t.durum, u.acilis), ('hazir', 2));
  });

  dene('izin bir kez sorulur', (z, u, t, s) {
    z.elapse(const Duration(seconds: 5));
    expect((t.durum, u.yazilan.length), ('izin', 1));
    t.izinIste();
    expect(u.yazilan.length, 2);
    u.takili = [SahteUsb.terazi()];
    u.soyle({'olay': 'izin', 'ok': true});
    z.flushMicrotasks();
    expect(t.durum, 'hazir');
  }, usb: () => SahteUsb(izin: false));

  dene('fiyat tuşları', (z, u, t, s) {
    yazFiyat(s, '0,555');
    expect((s.fiyat, s.kurus), ('0,55', 55));
    s.bas('sil');
    expect(s.fiyat, '0,5');
    s.fiyatSec();
    s.bas('7');
    expect(s.fiyat, '7');
    s.fiyatYaz('');
    s.bas(',');
    expect(s.fiyat, '0,');
    yazFiyat(s, '');
    s.fiyatYaz('123456');
    s.bas('7');
    expect(s.fiyat, '123456');
  });
}
