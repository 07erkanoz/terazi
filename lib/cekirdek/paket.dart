/// TEM'in 16 baytlık paketleri (LifeOS Terazi · paket.rs'nin karşılığı).
///
///     I          0B9\r\n      fiş ve aygıt numarası
///     +   0.005kg 70\r\n      ağırlık: durum, boşluk, 7 hane, birim, net imi, denetim toplamı
///     t       0kg 76\r\n      dara
///
/// Denetim toplamı tutmayan paket asla ağırlık olarak gösterilmez.
library;

const int paketBoyu = 16;

class Agirlik {
  /// Terazinin yazdığı haneler, işaretiyle: "0.005". Ondalık sayıya çevrilmez.
  final String deger, birim;
  final bool dengede, net;
  const Agirlik(this.deger, this.birim, {required this.dengede, required this.net});

  @override
  bool operator ==(Object o) => o is Agirlik && o.deger == deger && o.birim == birim && o.dengede == dengede && o.net == net;
  @override
  int get hashCode => Object.hash(deger, birim, dengede, net);
  @override
  String toString() => '$deger $birim${dengede ? ' dengede' : ''}${net ? ' net' : ''}';
}

sealed class Paket {
  const Paket();
}

class AgirlikPaketi extends Paket {
  final Agirlik a;
  const AgirlikPaketi(this.a);
}

/// Dara, tarih, fiş numarası…: sağlam olduğu bilinir, kullanılmaz.
class DigerPaket extends Paket {
  final String tur;
  const DigerPaket(this.tur);
}

/// Baytlar girer, tam paketler çıkar.
abstract class Cozucu {
  List<Paket> ekle(List<int> bayt);
}

int _toplam(List<int> b, int n) {
  var t = 0;
  for (var i = 0; i < n; i++) {
    t += b[i];
  }
  return t & 0xff;
}

final _sayi = RegExp(r'^(?:\d+\.?\d*|\.\d+)$');

/// "  0.005" → "0.005"; düz bir ondalık sayı değilse null.
String? sayiCoz(String ham) {
  final t = ham.trim().replaceAll(',', '.');
  final eksi = t.startsWith('-');
  final hane = (eksi || t.startsWith('+') ? t.substring(1) : t).trimLeft();
  return _sayi.hasMatch(hane) ? '${eksi ? '-' : ''}$hane' : null;
}

Paket? temCoz(List<int> p) {
  if (p.length != paketBoyu || p[14] != 13 || p[15] != 10) return null;
  final im = String.fromCharCodes(p, 12, 14);
  final yeni = RegExp(r'^[0-9A-Fa-f]{2}$').hasMatch(im) && int.parse(im, radix: 16) == _toplam(p, 12);
  if (!yeni && p[13] != _toplam(p, 13)) return null; // eski aygıtlar: tek baytlık toplam
  final tur = String.fromCharCode(p[0]);
  switch (tur) {
    case '+' || '-' || ' ':
      var deger = sayiCoz(String.fromCharCodes(p, 2, 9));
      if (deger == null) return null;
      final sifir = !deger.contains(RegExp('[1-9]'));
      if (tur == '-' && !deger.startsWith('-') && !sifir) deger = '-$deger';
      return AgirlikPaketi(Agirlik(deger, String.fromCharCodes(p, 9, 11).trim(), dengede: tur != ' ', net: p[yeni ? 11 : 12] == 0x4e));
    case 't':
      return sayiCoz(String.fromCharCodes(p, 2, 9)) == null ? null : const DigerPaket('t');
    case 'I' || 'd' || 'u' || 'p':
      return DigerPaket(tur);
  }
  return null;
}

/// Akış bir paketin ortasından başlayabilir, aralarında NUL taşıyabilir.
class TemAkis implements Cozucu {
  final List<int> _kalan = [];

  @override
  List<Paket> ekle(List<int> bayt) {
    _kalan.addAll(bayt);
    final cikan = <Paket>[];
    var bas = 0;
    for (var i = 1; i < _kalan.length; i++) {
      if (i - 1 < bas || _kalan[i - 1] != 13 || _kalan[i] != 10) continue;
      final son = i + 1;
      if (son - bas >= paketBoyu) {
        final p = temCoz(_kalan.sublist(son - paketBoyu, son));
        if (p != null) cikan.add(p);
      }
      bas = son;
    }
    _kalan.removeRange(0, bas);
    if (_kalan.length > 256) _kalan.removeRange(0, _kalan.length - paketBoyu); // başka aygıt ya da hız
    return cikan;
  }
}
