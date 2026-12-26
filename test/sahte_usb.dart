import 'dart:async';
import 'dart:typed_data';

import 'package:lifeos_terazi/usb.dart';

/// Sanal TEM terazi: "W"ye yanıt verir ya da kendiliğinden gönderir.
class SahteUsb implements Usb {
  final _olay = StreamController<Map<Object?, Object?>>.broadcast(sync: true);
  List<Map<Object?, Object?>> takili;
  final yazilan = <String>[];
  String? yanit;
  int acilis = 0;
  SahteUsb({bool takili = true, bool izin = true}) : takili = takili ? [terazi(izin: izin)] : [];

  static Map<Object?, Object?> terazi({bool izin = true}) =>
      {'yol': '/dev/bus/usb/001/004', 'vid': 0x04b4, 'pid': 3, 'ad': 'Cypress Semiconductor USB-UART LP', 'izin': izin};

  static String paket(String on12) {
    assert(on12.length == 12);
    final t = on12.codeUnits.fold(0, (a, b) => a + b) & 0xff;
    return '$on12${t.toRadixString(16).toUpperCase().padLeft(2, '0')}\r\n';
  }

  static String agirlik(String kg, {bool dengede = true}) => paket('${dengede ? '+' : ' '} ${kg.padLeft(7)}kg ');

  void soyle(Map<Object?, Object?> o) => _olay.add(o);
  void gonder(String s) => soyle({'olay': 'veri', 'bayt': Uint8List.fromList(s.codeUnits)});
  void tarti(String kg, {bool dengede = true}) => gonder(agirlik(kg, dengede: dengede));

  @override
  Stream<Map<Object?, Object?>> get olaylar => _olay.stream;
  @override
  Future<List<Map<Object?, Object?>>> liste() async => takili;
  @override
  Future<void> izinIste(String yol) async => yazilan.add('izin');
  @override
  Future<void> ac(String yol, int hiz) async => acilis++;
  @override
  Future<void> yaz(Uint8List bayt) async {
    yazilan.add(String.fromCharCodes(bayt));
    final y = yanit;
    if (y != null) Timer(const Duration(milliseconds: 50), () => gonder(y));
  }

  @override
  Future<void> kapat() async {}
  @override
  Future<void> ekranAcik(bool acik) async {}
  @override
  Future<bool> kucult() async => true;
  @override
  Future<int> surum() async => 36;
}
