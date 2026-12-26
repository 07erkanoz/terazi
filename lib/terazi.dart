import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ayar.dart';
import 'cekirdek/model.dart';
import 'cekirdek/paket.dart';
import 'metin.dart';
import 'usb.dart';

/// Ekranın gördüğü terazi (hizmet.rs ile terazi.cpp'nin karşılığı). Port uygulama açıkken onundur; istek yalnız kişi
/// Tart'a basınca, bir kez gider: onaylı terazide her "W" kayıt sayılabilir, döngüyle gönderilmez.
class Terazi extends ChangeNotifier {
  final Usb usb;
  final Ayar ayar;
  Terazi(this.usb, this.ayar) {
    _ayarIzi = _iz;
    ayar.addListener(_ayarDegisti);
    _dinle = usb.olaylar.listen(_olay);
    usb.surum().then((s) => _surum = s, onError: (_) {});
    _nabiz = Timer.periodic(const Duration(seconds: 1), (_) => _baglan());
    _baglan();
  }

  /// "hazir", "yok", "cok", "izin", "mesgul", "sessiz", "anlasilmadi", "port"; "" ilk yanıta kadar.
  String durum = '';
  String agirlik = '', birim = '';
  bool dengede = false, net = false;

  /// Terazi kendiliğinden gönderiyor (TEM: 10.3 On).
  bool surekli = false;
  bool bekliyor = false;
  bool kucuk = false; // küçük pencerede
  List<Aday> portlar = const [];

  void Function(String deger, String birim, bool net)? tartildi;
  void Function(String yazi)? kopyalandi;

  Model get model => _okuyucu?.model ?? ayar.model ?? modeller[0];
  int get kapasite => model.kapasiteler.contains(ayar.kapasite) ? ayar.kapasite : 15;
  bool get bagli => _acik;

  late final StreamSubscription<Object?> _dinle;
  late final Timer _nabiz;
  Okuyucu? _okuyucu;
  bool _acik = false, _baglaniyor = false, _bitti = false;
  final _sorulan = <String>{}; // izin bir takılışta bir kez kendiliğinden sorulur
  String? _izinYolu;
  int _surum = 0, _bayt = 0;
  bool _istendi = false, _yanitlandi = false;
  Agirlik? _son;
  Timer? _sureDoldu, _sessizlik, _yalniz;
  DateTime? _sonCanli;

  late (String?, String?, int) _ayarIzi;
  (String?, String?, int) get _iz => (ayar.model?.id, ayar.port, ayar.hiz);

  void _ayarDegisti() {
    if (_iz != _ayarIzi) {
      _ayarIzi = _iz;
      _birak();
      agirlik = '';
      usb.kapat().whenComplete(_baglan);
    }
    notifyListeners();
  }

  void _birak() {
    _acik = false;
    _okuyucu = null;
    _son = null;
    _sonCanli = null;
    _istendi = bekliyor = surekli = false;
    _sureDoldu?.cancel();
    _sessizlik?.cancel();
    _yalniz?.cancel();
  }

  void _hata(String ad) {
    if (durum == ad && agirlik.isEmpty && !bekliyor && !surekli) return;
    durum = ad;
    agirlik = ''; // eski ağırlık bununki sanılmasın
    bekliyor = surekli = false;
    notifyListeners();
  }

  Future<void> _baglan() async {
    if (_acik || _baglaniyor || _bitti) return;
    _baglaniyor = true;
    final iz = _ayarIzi;
    try {
      final yeni = Aday.hepsi(await usb.liste());
      if (_bitti) return;
      if (!listEquals([for (final a in yeni) a.yol], [for (final a in portlar) a.yol])) {
        portlar = yeni;
        notifyListeners();
      }
      final (s, h) = sec(yeni, port: ayar.port, model: ayar.model);
      if (s == null) return _hata(h!);
      if (!s.aday.izin) {
        _izinYolu = s.aday.yol;
        _hata('izin');
        if (_sorulan.add(s.aday.yol)) await usb.izinIste(s.aday.yol);
        return;
      }
      _okuyucu = Okuyucu(s.model, otomatik: s.otomatik); // ilk baytlar `ac` dönmeden gelebilir
      _bayt = 0;
      await usb.ac(s.aday.yol, ayar.hiz);
      if (_bitti || iz != _ayarIzi) {
        _birak();
        await usb.kapat(); // bu arada ayar değişti: yenisiyle açılır
        return;
      }
      _acik = true;
      if (agirlik.isEmpty || durum != 'hazir') durum = 'hazir';
      notifyListeners();
    } on PlatformException catch (e) {
      _okuyucu = null;
      _hata(e.code);
    } finally {
      _baglaniyor = false;
    }
  }

  /// "İzin ver" düğmesi: Android'in penceresi yeniden açılır.
  void izinIste() {
    final y = _izinYolu;
    if (y != null) usb.izinIste(y);
  }

  void _olay(Map<Object?, Object?> o) {
    switch (o['olay']) {
      case 'veri':
        _veri(o['bayt'] as Uint8List);
      case 'koptu':
        if (_acik) {
          _birak();
          usb.kapat();
          _hata('port');
        }
      case 'cikti':
        _sorulan.clear();
        if (!_acik) _baglan();
      case 'takildi':
        _baglan();
      case 'izin':
        if (o['ok'] == true) _baglan();
      case 'tart':
        tart();
      case 'kucuk':
        kucuk = o['acik'] == true;
        notifyListeners();
    }
  }

  void _veri(Uint8List bayt) {
    final ok = _okuyucu;
    if (ok == null) return;
    _bayt += bayt.length;
    final once = ok.model;
    final paketler = ok.ekle(bayt);
    if (ok.model.id != once.id) notifyListeners(); // verisi başka markanınmış: Ayarlar onunki olur
    for (final p in paketler) {
      if (p is! AgirlikPaketi) continue;
      final a = p.a;
      final canli = !_istendi || ok.model.istek == null;
      if (canli) {
        _sonCanli = DateTime.now();
        _yalniz?.cancel();
        _yalniz = Timer(const Duration(seconds: 3), _sustu);
      }
      _yanitlandi = true;
      if (!canli || _son != a) _tarti(a, canli);
      _son = a;
    }
    _sessizlik?.cancel();
    if (_istendi && _yanitlandi) _sessizlik = Timer(const Duration(milliseconds: 120), _istekBitti);
  }

  /// Kapatıldı ya da arada bir gönderiyor: ekrandaki ağırlık artık canlı değil, son tartım olarak kalır.
  void _sustu() {
    _sonCanli = null;
    _son = null;
    surekli = false;
    notifyListeners();
  }

  void _istekBitti() {
    _istendi = false;
    _sureDoldu?.cancel();
  }

  void _tarti(Agirlik a, bool canli) {
    durum = 'hazir';
    agirlik = a.deger;
    birim = a.birim;
    dengede = a.dengede;
    net = a.net;
    surekli = canli;
    final istenen = bekliyor && (!canli || dengede); // canlıda: dengede olan ilk ağırlık
    if (istenen) bekliyor = false;
    notifyListeners();
    if (istenen && dengede) _al();
  }

  void _al() {
    if (ayar.otoKopya) kopyala(agirlik, birim);
    tartildi?.call(agirlik, birim, net);
  }

  void tart() {
    if (surekli) {
      if (dengede && agirlik.isNotEmpty) _al();
      return;
    }
    if (bekliyor || !_acik) return;
    bekliyor = true;
    agirlik = '';
    notifyListeners();
    final c = _sonCanli;
    if (_istendi || (c != null && DateTime.now().difference(c) < const Duration(seconds: 1))) return;
    _istendi = true;
    _yanitlandi = false;
    _bayt = 0;
    _sureDoldu?.cancel();
    _sureDoldu = Timer(const Duration(milliseconds: 2500), () {
      if (!_istendi) return;
      _istendi = false;
      if (!_yanitlandi) _hata(_bayt == 0 ? 'sessiz' : 'anlasilmadi');
    });
    final istek = model.istek;
    if (istek != null) {
      usb.yaz(Uint8List.fromList(istek.codeUnits)).catchError((Object _) {
        if (_acik) _olay({'olay': 'koptu'});
      });
    }
  }

  /// Ağırlık ekrandan gider; canlı olan kalır.
  void birak() {
    if (surekli || bekliyor || agirlik.isEmpty) return;
    agirlik = '';
    net = false;
    notifyListeners();
  }

  void kopyala(String sayi, String birim) {
    if (sayi.isEmpty) return;
    final y = ayar.birimle ? '${yaz(sayi)} $birim' : yaz(sayi);
    Clipboard.setData(ClipboardData(text: y));
    if (_surum < 33) kopyalandi?.call(y); // Android 13'ten beri kopyalananı sistem kendisi gösterir
  }

  @override
  void dispose() {
    _bitti = true;
    _birak();
    _nabiz.cancel();
    _dinle.cancel();
    ayar.removeListener(_ayarDegisti);
    usb.kapat();
    super.dispose();
  }
}
