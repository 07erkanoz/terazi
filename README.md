# LifeOS Terazi (Android)

USB terazinin ağırlığını telefonda gösterir: ağırlık × kilo fiyatı = tutar, son tartımlar ve toplam. LifeOS Terazi'nin
(LifeosArch, `apps/terazi`) Flutter karşılığıdır.

- `lib/cekirdek`: TEM paketleri, diğer markaların yazı satırları, model tablosu
- `lib/terazi.dart`: bağlantı ve tartım · `lib/tartim.dart`: fiyat ve liste kuralları
- `android/…/MainActivity.kt`: USB seri port ve küçük pencere
- `tasarim/`: onaylanan ekran tasarımı

Teraziye yalnız Tart'a basılınca bir `W` gönderilir. `D` terazinin yasal tartım belleğini siler, asla gönderilmez.

```bash
flutter test
flutter build apk --release --target-platform android-arm64
```

Yazı tipi Inter, SIL Open Font License (`fonts/Inter-LICENSE.txt`).
