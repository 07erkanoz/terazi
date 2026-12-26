/// Tanınan teraziler ve yongalar (model.rs ile oku.rs'nin seçimi). Yeni marka eklemek bir kayıt eklemektir.
library;

import 'paket.dart';
import 'satir.dart';

typedef IkiDil = (String tr, String en);

class Model {
  final String id;
  final IkiDil ad;

  /// Bir tartım için bir kez gönderilir; null: terazi yalnız dinlenir. Terazide bir şeyi değiştiren ya da silen komut
  /// asla olmaz (TEM: "D" yasal tartım belleğini siler, "A" okur).
  final String? istek;
  final Cozucu Function() cozucu;

  /// Kullanıcı bu modeli seçtiyse herhangi bir USB seri port onun olabilir.
  final bool herPort;
  final List<int> hizlar, kapasiteler;
  final IkiDil hizNotu, menu, sessiz;
  final List<(String, IkiDil)> ayarlar;
  final IkiDil? canli;
  const Model({required this.id, required this.ad, this.istek, required this.cozucu, required this.herPort, required this.hizlar,
      required this.kapasiteler, required this.hizNotu, required this.menu, required this.sessiz, required this.ayarlar, this.canli});
}

final List<Model> modeller = [
  Model(
    id: 'tem',
    ad: ('TEM', 'TEM'),
    istek: 'W\r\n',
    cozucu: TemAkis.new,
    herPort: false,
    hizlar: const [9600, 19200, 38400, 57600, 115200],
    kapasiteler: const [6, 15, 30],
    hizNotu: ('Terazideki 10.5 ayarıyla aynı', 'The same as setting 10.5 on the scale'),
    menu: (
      "Bunlar terazinin kendi tuşlarıyla açılır. F'ye 3 saniye basın; F menüyü (10), →0← alt menüyü (.3) ilerletir, T değeri değiştirir. Çıkmak için yine F'ye 3 saniye basın, teraziyi kapatıp açın.",
      "These are set with the scale's own keys. Hold F for 3 seconds; F goes to the next menu (10), →0← to the next line in it (.3), T changes the value. Hold F again to leave, then turn the scale off and on."
    ),
    ayarlar: const [
      ('10.1', ('Haberleşme açık (On) olmalı', 'Communication must be On')),
      ('10.3', ('On: ağırlık kendiliğinden gelir, ürün kalkınca fiyat sıfırlanır', 'On: the weight comes by itself, the price is cleared when the product goes')),
      ('10.5', ('Hız, fabrika çıkışı 9600', 'Speed, 9600 from the factory')),
    ],
    sessiz: ('Terazi açık mı, bakın. Açıksa 10.1 ayarı On olmalı.', 'Check that the scale is on. If it is, its setting 10.1 must be On.'),
    canli: ("Ağırlığın kendiliğinden gelmesi için terazideki 10.3 ayarını açın. Nasıl yapılacağı Ayarlar'da yazıyor.", 'To let the weight come by itself, turn on setting 10.3 on the scale. Settings tells how.'),
  ),
  Model(
    id: 'surekli',
    ad: ('Diğer markalar', 'Other makes'),
    cozucu: SatirAkis.new,
    herPort: true,
    hizlar: const [1200, 2400, 4800, 9600, 19200, 38400, 57600, 115200],
    kapasiteler: const [6, 15, 30, 60, 150],
    hizNotu: ('Terazinin menüsündeki hızla aynı', "The same as in the scale's menu"),
    menu: ('Terazinin kendi menüsünde ya da kılavuzunda bulunur.', "In the scale's own menu; see its manual."),
    ayarlar: const [
      ('1', ('Sürekli gönderme (Continuous, Stream) açık olmalı', 'Continuous sending (Stream) must be on')),
      ('2', ('Ağırlık birimiyle gitmeli: kg, g ya da lb', 'The weight must come with its unit: kg, g or lb')),
      ('3', ('Hız burada seçilenle aynı olmalı', 'Its speed must be the one chosen here')),
    ],
    sessiz: ('Terazi açık mı, bakın. Açıksa menüsünden sürekli göndermeyi (Continuous) açın.', 'Check that the scale is on. If it is, turn continuous sending on in its menu.'),
  ),
];

Model? modelBul(String? id) => modeller.where((m) => m.id == id).firstOrNull;

/// USB seri yongaları: arkasındaki model ve yonganın tek başına yeterli kanıt olup olmadığı. TI TUSB3410 Android'de yok:
/// açılışta kendisine yazılım yüklenmesini ister, onu Linux çekirdeği yapar.
const cipler = <(int, int, String, bool)>[
  (0x04b4, 0x0003, 'tem', true),
  (0x0403, 0x6001, 'tem', false),
  (0x0403, 0x6010, 'tem', false),
  (0x0403, 0x6011, 'tem', false),
  (0x0403, 0x6014, 'tem', false),
  (0x1a86, 0x7523, 'surekli', false),
  (0x1a86, 0x5523, 'surekli', false),
  (0x067b, 0x2303, 'surekli', false),
  (0x067b, 0x23a3, 'surekli', false),
  (0x10c4, 0xea60, 'surekli', false),
];

/// Takılı bir USB seri port.
class Aday {
  final String yol, ad;

  /// Fişe her takılışta değişen yol yerine ayarda saklanan kimlik: "04b4:0003", aynısından ikincisi "04b4:0003#2".
  final String kimlik;
  final bool izin, kesin;
  final Model? model;
  const Aday({required this.yol, required this.ad, required this.kimlik, required this.izin, this.model, this.kesin = false});

  static List<Aday> hepsi(List<Map<Object?, Object?>> ham) {
    final sayac = <String, int>{};
    return [
      for (final a in ham)
        () {
          final vid = a['vid'] as int, pid = a['pid'] as int;
          String on(int v) => v.toRadixString(16).padLeft(4, '0');
          final k = '${on(vid)}:${on(pid)}';
          final n = sayac[k] = (sayac[k] ?? 0) + 1;
          final cip = cipler.where((c) => c.$1 == vid && c.$2 == pid).firstOrNull;
          final ad = a['ad'] as String? ?? '';
          return Aday(yol: a['yol'] as String, ad: ad.isEmpty ? k : ad, kimlik: n == 1 ? k : '$k#$n', izin: a['izin'] == true,
              model: modelBul(cip?.$3), kesin: cip?.$4 ?? false);
        }()
    ];
  }
}

class Secim {
  final Aday aday;
  final Model model;

  /// Model yalnız bir tahmin: gelen veri düzeltebilir.
  final bool otomatik;
  const Secim(this.aday, this.model, this.otomatik);
}

/// Kullanıcının seçtiği; gerisi tek terazi takılıyken kendiliğinden. Hata: "yok" ya da "cok".
(Secim?, String?) sec(List<Aday> portlar, {String? port, Model? model}) {
  final otomatik = model == null;
  if (port != null) {
    final a = portlar.where((a) => a.kimlik == port).firstOrNull;
    return a == null ? (null, 'yok') : (Secim(a, model ?? a.model ?? modeller[0], otomatik), null);
  }
  // en güvenilir tür; sıradan kablo ya da bilinmeyen port ancak daha iyisi yoksa
  int? sira(Aday a) {
    final m = model, b = a.model;
    if (m == null && b == null) return null;
    if (m != null && b?.id != m.id) return !m.herPort ? null : a.kesin ? 3 : b != null ? 1 : 2;
    return a.kesin ? 0 : 1;
  }

  final siralar = portlar.map(sira).whereType<int>();
  if (siralar.isEmpty) return (null, 'yok');
  final iyi = siralar.reduce((a, b) => a < b ? a : b);
  final ayni = portlar.where((a) => sira(a) == iyi).toList();
  if (ayni.length > 1) return (null, 'cok');
  return (Secim(ayni[0], model ?? ayni[0].model ?? modeller[0], otomatik), null);
}

/// Bir portun okuyucuları. Model otomatikken hepsi dinler, ağırlığı ilk bulan kalır.
class Okuyucu {
  List<(Model, Cozucu)> _hepsi;
  Okuyucu(Model model, {required bool otomatik})
      : _hepsi = [
          (model, model.cozucu()),
          if (otomatik)
            for (final m in modeller)
              if (m.id != model.id) (m, m.cozucu())
        ];

  Model get model => _hepsi.first.$1;

  List<Paket> ekle(List<int> bayt) {
    var ilk = const <Paket>[];
    for (final (i, o) in _hepsi.indexed) {
      final g = o.$2.ekle(bayt);
      if (g.any((p) => p is AgirlikPaketi)) {
        _hepsi = [o];
        return g;
      }
      if (i == 0) ilk = g;
    }
    return ilk;
  }
}
