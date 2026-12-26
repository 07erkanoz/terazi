import 'package:flutter/services.dart';

/// Android'in USB katmanı (MainActivity.kt). Testlerde sahtesi kullanılır.
abstract class Usb {
  Stream<Map<Object?, Object?>> get olaylar;
  Future<List<Map<Object?, Object?>>> liste();
  Future<void> izinIste(String yol);

  /// Açılamazsa [PlatformException]: kodu "yok", "izin", "mesgul" ya da "port".
  Future<void> ac(String yol, int hiz);
  Future<void> yaz(Uint8List bayt);
  Future<void> kapat();
  Future<void> ekranAcik(bool acik);
  Future<bool> kucult();
  Future<int> surum();
}

class AndroidUsb implements Usb {
  static const _k = MethodChannel('terazi/usb');
  @override
  final olaylar = const EventChannel('terazi/olay').receiveBroadcastStream().map((e) => e as Map<Object?, Object?>);
  @override
  Future<List<Map<Object?, Object?>>> liste() async => (await _k.invokeListMethod<Map<Object?, Object?>>('liste')) ?? [];
  @override
  Future<void> izinIste(String yol) => _k.invokeMethod('izin', {'yol': yol});
  @override
  Future<void> ac(String yol, int hiz) => _k.invokeMethod('ac', {'yol': yol, 'hiz': hiz});
  @override
  Future<void> yaz(Uint8List bayt) => _k.invokeMethod('yaz', {'bayt': bayt});
  @override
  Future<void> kapat() => _k.invokeMethod('kapat');
  @override
  Future<void> ekranAcik(bool acik) => _k.invokeMethod('ekranAcik', acik);
  @override
  Future<bool> kucult() async => await _k.invokeMethod<bool>('kucult') ?? false;
  @override
  Future<int> surum() async => await _k.invokeMethod<int>('surum') ?? 0;
}
