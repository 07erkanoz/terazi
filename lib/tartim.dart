import 'dart:async';

import 'package:flutter/foundation.dart';

import 'metin.dart';
import 'terazi.dart';

class Satir {
  final int no; // satırın kimliği: ağırlığı yenilenince aynı satır kalır
  final String deger, birim, saat;
  final bool net;
  final int kurus; // kilo fiyatı
  const Satir(this.no, this.deger, this.birim, this.net, this.saat, this.kurus);
  int get tutar => bedel(kilo(deger, birim), kurus);
}

double kilo(String deger, String birim) {
  final v = double.tryParse(deger) ?? 0;
  return switch (birim) { 'g' => v / 1000, 'lb' => v * 0.45359237, _ => v };
}

/// Kuruş. Son adıma kadar tam sayı: 1,005 kg × 1,00 = 1,01.
int bedel(double kg, int kurus) => kg > 0 && kurus > 0 ? ((kg * 1000000).round() * kurus / 1000000).round() : 0;

/// Fiyat ve son tartımlar (Tartim.qml ile Fiyat.qml'in kuralları). Kasa değildir: ürün ve müşteri yoktur.
///
/// Her Tart kendi satırını açar ve o satır bir daha değişmez: tartı sıfıra inmeden ürün değişebilir (26.12.2026, gerçek
/// kullanım; LifeOS'taki "aynı ürün, satırı yenile" kuralı burada bırakıldı). Yalnız fiyatsız tartılan satır, sonradan
/// yazılan fiyatı bekler. Fiyat ürün konmadan önce ya da sonra yazılır, ürün gidene kadar kalır. Canlı terazide
/// tartı boşalınca ürünün son dengeli ağırlığı Tart'a basılmadan listeye geçer ve fiyat silinir. Yalnız istekle yanıtlayan
/// terazide bu, başka bir ağırlık gelince anlaşılır.
class Tartim extends ChangeNotifier {
  final Terazi terazi;
  Tartim(this.terazi) {
    terazi.addListener(_degisti);
    terazi.tartildi = _tartildi;
  }

  final List<Satir> liste = []; // en yenisi başta
  String fiyat = ''; // yazıldığı gibi: "45,90"
  bool fiyatSecili = false; // dokunuldu: yazılan yerine geçer
  int kurus = 0;

  double _fiyatli = 0; // fiyatın birlikte göründüğü ağırlık; 0: fiyat ürününü bekliyor
  bool _guncel = false; // ilk satır tartıdaki ürün
  bool _acik = false; // ilk satır fiyatsız tartıldı, fiyatını bekliyor
  Timer? _cift; // çift dokunuş iki satır açmasın
  bool _canliydi = false, _sifirlaniyor = false;
  bool _silindi = false; // satırı silindi ama ürün hâlâ tartıda: kendiliğinden geri gelmez
  (String, String, bool)? _son; // canlı: ürünün bir an kıpırdamadan duran son ağırlığı
  String _onceki = '';
  Timer? _durdu;
  int _no = 0;

  double get simdi => terazi.agirlik.isEmpty ? 0 : kilo(terazi.agirlik, terazi.birim);
  int get tutar => bedel(simdi, kurus);
  int get toplam => liste.fold(0, (t, s) => t + s.tutar);
  bool get sifirlanir => fiyat.isNotEmpty || terazi.agirlik.isNotEmpty;

  static final _bicim = RegExp(r'^\d{0,6}([.,]\d{0,2})?$'); // binlik ayırıcı yok: "1.250" iki anlama gelirdi
  static bool fiyatOlur(String y) => _bicim.hasMatch(y);

  void bas(String tus) {
    var y = fiyatSecili ? '' : fiyat;
    if (tus == 'sil') {
      y = y.isEmpty ? '' : y.substring(0, y.length - 1);
    } else if (tus == ',') {
      y = (y.isEmpty ? '0' : y) + virgul;
    } else {
      y = (y == '0' ? '' : y) + tus;
    }
    fiyatYaz(y);
  }

  void fiyatYaz(String y) {
    fiyatSecili = false;
    if (fiyatOlur(y)) _fiyat(y);
    notifyListeners();
  }

  void fiyatSec() {
    fiyatSecili = fiyat.isNotEmpty;
    notifyListeners();
  }

  void _fiyat(String y) {
    fiyat = y;
    final k = ((double.tryParse('0${y.replaceAll(',', '.')}') ?? 0) * 100).round();
    if (k == kurus) return;
    kurus = k;
    if (k > 0) _silindi = false; // yeniden fiyatlandı: isteniyor
    _fiyatla();
  }

  void _fiyatiSil() {
    fiyatSecili = false;
    _fiyat('');
  }

  void _yeniUrun() {
    _guncel = _silindi = false;
    _fiyatli = 0;
    _son = null;
    _durdu?.cancel();
    _fiyatiSil();
  }

  void _kalkti() {
    final s = _son;
    if (s != null && !_guncel) _ekle(s.$1, s.$2, s.$3);
    if (_fiyatli > 0) return _yeniUrun();
    _guncel = _silindi = false; // sıradaki ürün için yazılan fiyat kalır
    _son = null;
    _durdu?.cancel();
  }

  void _ekle(String deger, String birim, bool net) {
    final n = DateTime.now();
    String iki(int v) => '$v'.padLeft(2, '0');
    liste.insert(0, Satir(++_no, deger, birim, net, '${iki(n.hour)}:${iki(n.minute)}', kurus));
    if (liste.length > 200) liste.removeLast();
  }

  void _fiyatla() {
    if (_sifirlaniyor) return;
    if (_guncel && _acik && liste.isNotEmpty) {
      final s = liste.first;
      liste[0] = Satir(s.no, s.deger, s.birim, s.net, s.saat, kurus);
    }
    if (kurus > 0 && simdi > 0 && terazi.dengede) {
      _fiyatli = simdi;
      if (terazi.surekli && _son == null) _durdur();
    }
  }

  void sifirla() {
    if (terazi.surekli && simdi > 0) {
      // ürün hâlâ tartıda: yeni fiyat yazılana kadar satırı fiyatını korur
      _sifirlaniyor = true;
      _fiyatli = 0;
      _son = null;
      _durdu?.cancel();
      _fiyatiSil();
      _sifirlaniyor = false;
    } else {
      _yeniUrun();
      terazi.birak();
    }
    notifyListeners();
  }

  void _birakildi() {
    if (_guncel) {
      _silindi = true;
      _son = null;
      _durdu?.cancel();
    }
    _guncel = false;
  }

  void sil(Satir s) {
    final i = liste.indexWhere((x) => x.no == s.no);
    if (i < 0) return;
    if (i == 0) _birakildi();
    liste.removeAt(i);
    notifyListeners();
  }

  void temizle() {
    _birakildi();
    liste.clear();
    notifyListeners();
  }

  void _durdur() {
    _durdu?.cancel();
    _durdu = Timer(const Duration(milliseconds: 500), () {
      if (_silindi || !terazi.surekli || !terazi.dengede || simdi <= 0) return;
      _son = (terazi.agirlik, terazi.birim, terazi.net);
    });
  }

  void _degisti() {
    _izle();
    notifyListeners();
  }

  void _izle() {
    if (terazi.agirlik.isEmpty) {
      if (_canliydi && !terazi.bekliyor) _kalkti(); // canlı terazi gitti: üstüne ne konduğu artık görülmez
      _canliydi = false;
      _onceki = '';
      return;
    }
    if (terazi.bekliyor && !terazi.surekli) return;
    _canliydi = terazi.surekli;
    if (terazi.surekli) {
      final su = terazi.dengede ? terazi.agirlik : '';
      if (simdi <= 0) {
        _kalkti(); // dengede olmasa da: çabuk bir el sıradakini hemen koyar
      } else if (su != _onceki) {
        su.isNotEmpty ? _durdur() : _durdu?.cancel();
      }
      _onceki = su;
    } else if (_fiyatli > 0 && (simdi - _fiyatli).abs() > 0.0005) {
      _yeniUrun();
    } else if (simdi <= 0) {
      _guncel = false;
    }
    _fiyatla();
  }

  void _tartildi(String deger, String birim, bool net) {
    if (kilo(deger, birim) <= 0) return; // boş tartı
    final ayni = _guncel && liste.isNotEmpty && liste.first.deger == deger && liste.first.birim == birim;
    if (ayni && _cift != null) return;
    _cift?.cancel();
    _cift = Timer(const Duration(milliseconds: 700), () => _cift = null);
    // fiyatı sonradan yazılan satır bu Tart'la kapanır; gerisi yeni satırdır
    if (!(ayni && _acik && kurus > 0)) _ekle(deger, birim, net);
    _acik = kurus == 0;
    _guncel = true;
    _silindi = false;
    fiyatSecili = fiyat.isNotEmpty; // sıradaki rakam eski fiyatın ucuna eklenmez, yerine geçer
    notifyListeners();
  }

  @override
  void dispose() {
    _durdu?.cancel();
    _cift?.cancel();
    terazi.removeListener(_degisti);
    terazi.tartildi = null;
    super.dispose();
  }
}
