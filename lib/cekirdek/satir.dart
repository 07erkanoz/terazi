/// Ağırlığını yazı satırıyla durmadan gönderen teraziler (satir.rs'nin karşılığı):
///
///     ST,GS,+  1.235kg      dengede, brüt       (A&D, T-Scale…)
///     US,NT,-  0.250kg      oynuyor, net
///     S D      1.235 kg     oynuyor             (Mettler Toledo SICS)
///     ?   1.235 kg          oynuyor             (Kern, Radwag)
///         1.235 kg          durum yok: bir süre aynı kalınca dengede sayılır
///
/// Denetim toplamı yoktur; bu yüzden her parçası anlaşılmayan ya da birimi yazılmayan satır ağırlık değildir.
library;

import 'paket.dart';

const _ayniGerek = 3;

/// Satırın paketi ve dengeyi terazinin kendisinin söyleyip söylemediği.
(Paket, bool)? satirCoz(List<int> satir) {
  if (satir.any((b) => b >= 0x7f || (b < 0x20 && !(b >= 9 && b <= 13)))) return null;
  final y = String.fromCharCodes(satir).trim();
  if (y.length > 48 || y.codeUnits.any((b) => b < 0x20)) return null;
  final bas = y.indexOf(RegExp(r'[0-9+\-.]'));
  if (bas < 0) return null;
  final govde = y.substring(bas);
  final son = govde.lastIndexOf(RegExp(r'[0-9.]')) + 1;
  if (son == 0) return null;
  final deger = sayiCoz(govde.substring(0, son));
  if (deger == null || deger.endsWith('.')) return null;
  final birim = govde.substring(son).trim().toLowerCase();
  if (!const {'kg', 'g', 'lb'}.contains(birim)) return null;
  final sozler = y.substring(0, bas).split(RegExp('[, :]')).where((s) => s.isNotEmpty).toList();
  bool? dengede;
  var net = false, dara = false;
  if (sozler.length == 2 && sozler[0] == 'S' && (sozler[1] == 'S' || sozler[1] == 'D')) {
    dengede = sozler[1] == 'S';
  } else {
    for (final s in sozler) {
      switch (s) {
        case 'ST':
          dengede = true;
        case 'US' || '?':
          dengede = false;
        case 'GS' || 'G':
          break;
        case 'NT' || 'N':
          net = true;
        case 'TR' || 'T':
          dara = true;
        default:
          return null; // OL (fazla ağır), fiyat, ad: ağırlık değil
      }
    }
  }
  if (dara) return (const DigerPaket('t'), true);
  return (AgirlikPaketi(Agirlik(deger, birim, dengede: dengede == true, net: net)), dengede != null);
}

class SatirAkis implements Cozucu {
  List<int> _kalan = [];
  bool _basladi = false;
  Agirlik? _son;
  int _ayni = 0;

  @override
  List<Paket> ekle(List<int> bayt) {
    final cikan = <Paket>[];
    for (final ham in bayt) {
      final b = ham & 0x7f; // 7 veri biti ve eşlik 8 bit okununca eşlik en üst bittir
      if (b != 13 && b != 10 && b != 2 && b != 3) {
        _kalan.add(b);
        if (_kalan.length > 256) {
          _kalan = [];
          _basladi = false;
        }
        continue;
      }
      final satir = _kalan;
      _kalan = [];
      if (!_basladi) {
        _basladi = true; // ilk satır ortasından yakalanmış olabilir: "11.235" → "1.235"
        continue;
      }
      switch (satirCoz(satir)) {
        case (AgirlikPaketi(:final a), final soyledi):
          _ayni = _son == a ? _ayni + 1 : 1;
          _son = a;
          cikan.add(AgirlikPaketi(soyledi ? a : Agirlik(a.deger, a.birim, dengede: _ayni >= _ayniGerek, net: a.net)));
        case (final p, _):
          cikan.add(p);
        case null:
          break;
      }
    }
    return cikan;
  }
}
