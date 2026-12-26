import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cekirdek/model.dart';

/// Kullanıcının seçimleri. Tartımlar ve fiyat buraya yazılmaz.
class Ayar extends ChangeNotifier {
  final SharedPreferences _p;
  Ayar(this._p);

  Model? get model => modelBul(_p.getString('model'));
  String? get port => _p.getString('port');
  int get hiz => _p.getInt('hiz') ?? 9600;
  int get kapasite => _p.getInt('kapasite') ?? 15;
  bool get otoKopya => _p.getBool('otoKopya') ?? true;
  bool get birimle => _p.getBool('birimle') ?? false;
  bool get tuslar => _p.getBool('tuslar') ?? true;
  int get fisEni => _p.getInt('fisEni') ?? 80;
  String get fisBaslik => _p.getString('fisBaslik') ?? '';

  void yaz(String ad, Object? deger) {
    switch (deger) {
      case null:
        _p.remove(ad);
      case final bool v:
        _p.setBool(ad, v);
      case final int v:
        _p.setInt(ad, v);
      case final String v:
        _p.setString(ad, v);
    }
    notifyListeners();
  }
}
