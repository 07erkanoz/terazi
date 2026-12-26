import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ayar.dart';
import 'metin.dart';
import 'parcalar.dart';
import 'tartim.dart';
import 'tema.dart';
import 'terazi.dart';

/// Ekranların ortak eli: durum, eylemler.
class Is {
  final Terazi terazi;
  final Tartim tartim;
  final Ayar ayar;
  final VoidCallback kucult, yazdir, ayarlar;
  const Is(this.terazi, this.tartim, this.ayar, {required this.kucult, required this.yazdir, required this.ayarlar});
}

List<Widget> durumHaplari(Terazi z, Renk r) => [
      if (z.bekliyor)
        Hap(t('Tartılıyor…', 'Weighing…'), r.accentText, r.soft)
      else if (z.agirlik.isNotEmpty)
        z.dengede ? Hap(t('Dengede', 'Stable'), r.green, r.greenSoft, simge: 'tik') : Hap(t('Oynuyor', 'Moving'), r.yellow, r.yellowSoft),
      if (z.net && z.agirlik.isNotEmpty) Hap(t('Net', 'Net'), r.accentText, r.soft),
    ];

class TartimSayfasi extends StatelessWidget {
  final Is i;
  const TartimSayfasi(this.i, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        // alçak pencere (bölünmüş ekran, yatay dış ekran): sığmayan kaydırılır
        Widget sigdir(double enAz, Widget w) =>
            k.maxHeight >= enAz ? w : SingleChildScrollView(child: SizedBox(height: enAz, child: w));
        if (k.maxWidth < 560) return sigdir(590, _dar());
        final sol = Column(children: [
          Expanded(child: IbreKarti(i)),
          const SizedBox(height: 14),
          TutarKarti(i.tartim, i.terazi, buyuk: true),
          const SizedBox(height: 14),
          _tartSatiri(60),
        ]);
        // üç sütun yalnız geniş tablette: katlanırın yan tutuşunda sayı tuşları dar ve uzun kalıyordu
        if (k.maxWidth >= 1000) {
          return sigdir(480, Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 340, child: sol),
            const SizedBox(width: 16),
            Expanded(flex: 350, child: FiyatKarti(i, buyuk: true)),
            const SizedBox(width: 16),
            Expanded(flex: 310, child: Column(children: [Expanded(child: SonTartimlar(i)), const SizedBox(height: 10), ListeAlti(i, dik: true)])),
          ]));
        }
        return sigdir(620, Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: 112, child: Column(children: [
            Expanded(flex: k.maxHeight < 740 ? 17 : 19, child: sol),
            const SizedBox(height: 14),
            Expanded(flex: 10, child: SonTartimlar(i)),
          ])),
          const SizedBox(width: 16),
          Expanded(flex: 100, child: Column(children: [
            Expanded(child: FiyatKarti(i, buyuk: true)),
            const SizedBox(height: 14),
            ListeAlti(i, dik: false, toplamDik: true),
          ])),
        ]));
      });

  Widget _dar() => Column(children: [
        Expanded(flex: 100, child: IbreKarti(i)),
        const SizedBox(height: 10),
        TutarKarti(i.tartim, i.terazi),
        const SizedBox(height: 10),
        Expanded(flex: 158, child: FiyatKarti(i)),
        const SizedBox(height: 10),
        _tartSatiri(54, sifirla: true),
        const SizedBox(height: 10),
      ]);

  Widget _tartSatiri(double boy, {bool sifirla = false}) {
    final z = i.terazi;
    return Row(children: [
      Expanded(child: Dugme(key: const Key('tart'), tur: Tur.koyu, simge: 'tart', yazi: t('Tart', 'Weigh'), punto: 18, boy: boy, is_: z.durum == 'hazir' && !z.bekliyor ? z.tart : null)),
      if (sifirla) ...[
        const SizedBox(width: 9),
        Dugme(key: const Key('sifirla'), tur: Tur.uyari, simge: 'sifirla', aciklama: t('Sıfırla', 'Reset'), boy: boy, en: boy, is_: i.tartim.sifirlanir ? i.tartim.sifirla : null),
      ],
      const SizedBox(width: 9),
      Dugme(simge: 'kopya', aciklama: t('Kopyala', 'Copy'), boy: boy, en: boy, is_: z.agirlik.isEmpty ? null : () => z.kopyala(z.agirlik, z.birim)),
      const SizedBox(width: 9),
      Dugme(simge: 'pencere', aciklama: t('Küçük pencere', 'Small window'), boy: boy, en: boy, is_: i.kucult),
    ]);
  }
}

class IbreKarti extends StatelessWidget {
  final Is i;
  const IbreKarti(this.i, {super.key});

  static (String, String) _sorun(Terazi z) => switch (z.durum) {
        'yok' => (t('Terazi bulunamadı', 'No scale found'), t('Terazinin USB kablosunu telefona takın ve teraziyi açın. Takıldığı anda burada görünür.', "Plug the scale's USB cable into the phone and turn the scale on. It appears here the moment it is plugged in.")),
        'cok' => (t('Birden çok terazi takılı olabilir', 'More than one scale may be plugged in'), t("Ayarlar'da terazinin portunu seçin ya da öteki USB seri kablosunu çıkarın.", "Choose the scale's port in Settings, or unplug the other USB serial cable.")),
        'izin' => (t('Terazi için izin gerekiyor', 'The scale needs your permission'), t('Android, teraziyi okumadan önce size sorar. Açılan pencerede izin verin.', 'Android asks you before the scale can be read. Allow it in the window that opens.')),
        'mesgul' => (t('Teraziyi başka bir uygulama kullanıyor', 'Another app is using the scale'), t('Teraziyi okuyan uygulamayı kapatın. Terazi boşalır boşalmaz burada görünür.', 'Close the app that reads the scale. The scale appears here as soon as it is free.')),
        'sessiz' => (t('Terazi yanıt vermedi', 'The scale did not answer'), t2(z.model.sessiz)),
        'anlasilmadi' => (t('Terazinin gönderdiği veri okunamadı', "The scale's data could not be read"), t("Hız ya da model farklı olabilir. Ayarlar'dan terazinizinkini seçin.", 'The speed or the model may differ. Choose them in Settings as they are on the scale.')),
        _ => (t('Terazinin bağlantısı kesildi', 'The connection to the scale was lost'), t('USB kablosuna bakın. Terazi geri gelince burada görünür.', 'Check the USB cable. The scale appears here when it is back.')),
      };

  @override
  Widget build(BuildContext context) {
    final z = i.terazi, r = context.r;
    final iyi = z.durum == 'hazir' || z.durum == '';
    return SizedBox.expand(
        child: Kutu(
            child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: iyi ? KeyedSubtree(key: const ValueKey('ibre'), child: Center(child: _ibre(z, r))) : KeyedSubtree(key: ValueKey(z.durum), child: _hata(z, r)))));
  }

  Widget _ibre(Terazi z, Renk r) {
    final yaziSi = z.agirlik.isEmpty ? '–' : yaz(z.agirlik);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Ibre(
        oran: i.tartim.simdi / z.kapasite,
        son: z.kapasite,
        child: Padding(
          padding: const EdgeInsets.only(top: 104),
          child: Column(children: [
            SizedBox(
              height: 92,
              width: 268,
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(yaziSi,
                      key: const Key('agirlik'),
                      style: yazi(84, 720, z.agirlik.isEmpty ? r.muted : r.bright.withValues(alpha: i.tartim.simdi == 0 ? 0.35 : 1), aralik: -3.6, satir: 1.05))),
            ),
            Text(z.agirlik.isEmpty ? 'kg' : z.birim, style: yazi(19, 600, r.muted, satir: 1.2)),
            const SizedBox(height: 8),
            if (z.agirlik.isEmpty && !z.bekliyor)
              SizedBox(width: 230, child: Text(t('Teraziye koyun, sonra tartın', 'Put it on the scale and weigh'), textAlign: TextAlign.center, style: yazi(14, 500, r.muted)))
            else
              Transform.scale(scale: 1.12, child: Wrap(spacing: 7, children: durumHaplari(z, r))),
          ]),
        ),
      ),
    );
  }

  Widget _hata(Terazi z, Renk r) {
    final (ne, cozum) = _sorun(z);
    final izin = z.durum == 'izin';
    final dugmeler = [
      if (izin) Dugme(tur: Tur.ana, yazi: t('İzin ver', 'Allow'), punto: 15.5, boy: 48, en: 140, is_: z.izinIste),
      if (z.durum == 'sessiz' || z.durum == 'anlasilmadi') Dugme(tur: Tur.ana, yazi: t('Yeniden dene', 'Try again'), punto: 15.5, boy: 48, en: 150, is_: z.tart),
      if (z.durum == 'cok' || z.durum == 'anlasilmadi') Dugme(tur: z.durum == 'cok' ? Tur.ana : Tur.duz, yazi: t('Ayarlar', 'Settings'), punto: 15.5, boy: 48, en: 110, is_: i.ayarlar),
    ];
    return LayoutBuilder(
        builder: (_, k) => Center(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                    width: k.maxWidth.clamp(200, 380),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          if (k.maxHeight > 250)
                            Container(
                                width: 76,
                                height: 76,
                                margin: const EdgeInsets.only(bottom: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: izin ? r.soft : r.yellowSoft),
                                child: Cizgi(z.durum == 'sessiz' || z.durum == 'anlasilmadi' ? 'terazi' : 'usb', izin ? r.accentText : r.yellow, boy: 36)),
                          Text(ne, textAlign: TextAlign.center, style: yazi(19, 700, r.bright, aralik: -0.3)),
                          const SizedBox(height: 7),
                          Text(cozum, textAlign: TextAlign.center, style: yazi(13.5, 450, r.muted, satir: 1.4)),
                          if (dugmeler.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Wrap(spacing: 10, runSpacing: 8, children: dugmeler)),
                        ]))))));
  }
}

/// Tutar: tezgâhın öbür yanından okunan tek şey.
class TutarKarti extends StatelessWidget {
  final Tartim s;
  final Terazi z;
  final bool buyuk;
  const TutarKarti(this.s, this.z, {super.key, this.buyuk = false});
  @override
  Widget build(BuildContext context) {
    final r = context.r, var_ = s.tutar > 0;
    return Container(
      height: buyuk ? 124 : 98,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(buyuk ? 28 : 26),
          gradient: LinearGradient(colors: r.tutar, stops: const [0, 0.6, 1]),
          boxShadow: [BoxShadow(color: r.accent.withValues(alpha: 0.24), blurRadius: 22, offset: const Offset(0, 8))]),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: const _Daireler(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(buyuk ? 24 : 20, buyuk ? 15 : 12, buyuk ? 24 : 20, buyuk ? 8 : 5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(t('Tutar', 'Total'), style: yazi(14, 600, Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(var_ ? '${yaz(z.agirlik)} ${z.birim} × ${paraYaz(s.kurus)}' : '',
                      maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: yazi(13.5, 500, Colors.white))),
            ]),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: var_ ? (z.dengede ? 1 : 0.6) : 0.45, // oynuyor: daha fiyatı değil
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: tutarYaz(s.tutar), style: yazi(buyuk ? 64 : 49, 740, Colors.white, aralik: -2.2, satir: 1.1)),
                    TextSpan(text: ' $para', style: yazi(buyuk ? 29 : 23, 600, Colors.white.withValues(alpha: 0.9))),
                  ]), key: const Key('tutar'), maxLines: 1),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Daireler extends CustomPainter {
  const _Daireler();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = const Color(0x14ffffff);
    c.drawCircle(Offset(s.width - 42, 6), 100, p);
    c.drawCircle(Offset(s.width - 152, s.height + 34), 72, p);
  }

  @override
  bool shouldRepaint(_Daireler o) => false;
}

/// Kilo fiyatı ve sayı tuşları. Fiyat bir ürünündür, o gidince gider; hiçbir yere yazılmaz.
class FiyatKarti extends StatelessWidget {
  final Is i;
  final bool buyuk;
  const FiyatKarti(this.i, {super.key, this.buyuk = false});
  @override
  Widget build(BuildContext context) {
    final r = context.r, s = i.tartim, b = buyuk;
    final punto = b ? 44.0 : 34.0, ara = b ? 10.0 : 8.0;
    final etiket = Text(t('Kilo fiyatı', 'Price per kg'), style: yazi(13.5, 600, r.muted));
    final Widget deger = i.ayar.tuslar
        ? Semantics(
            label: t('Kilo fiyatı', 'Price per kg'),
            value: s.fiyat,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: s.fiyatSec,
              child: SizedBox(
                height: punto * 1.24,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(children: [
                    Container(
                        decoration: BoxDecoration(color: s.fiyatSecili ? r.accent.withValues(alpha: 0.35) : null, borderRadius: BorderRadius.circular(8)),
                        child: Text(s.fiyat.isEmpty ? '0${virgul}00' : s.fiyat,
                            key: const Key('fiyat'), style: yazi(punto, 720, s.fiyat.isEmpty ? r.muted.withValues(alpha: 0.45) : r.bright, aralik: -1.2, satir: 1.15))),
                    const SizedBox(width: 3),
                    if (!s.fiyatSecili) const _Imlec() else const SizedBox(width: 3),
                  ]),
                ),
              ),
            ),
          )
        : _Klavyeli(s, punto);
    return SizedBox.expand(
      child: Kutu(
        ic: b ? const EdgeInsets.fromLTRB(18, 14, 18, 18) : const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: r.accent, width: 2))),
            child: Row(children: [
              etiket,
              const SizedBox(width: 8),
              Expanded(child: deger),
              const SizedBox(width: 7),
              Text(para, style: yazi(b ? 25 : 20, 600, r.muted)),
            ]),
          ),
          SizedBox(height: ara + 2),
          Expanded(
            child: !i.ayar.tuslar
                ? const SizedBox()
                : Column(children: [
                    for (final (n, sira) in const [['7', '8', '9'], ['4', '5', '6'], ['1', '2', '3'], [',', '0', 'sil']].indexed) ...[
                      if (n > 0) SizedBox(height: ara),
                      Expanded(
                          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (final (m, tus) in sira.indexed) ...[
                          if (m > 0) SizedBox(width: ara),
                          Expanded(
                              child: Dugme(
                                  key: Key('tus$tus'),
                                  tur: Tur.tus,
                                  punto: b ? 28 : 25,
                                  yaricap: b ? 22 : 18,
                                  simge: tus == 'sil' ? 'sil' : null,
                                  yazi: tus == 'sil' ? null : tus == ',' ? virgul : tus,
                                  aciklama: tus == 'sil' ? t('Son rakamı sil', 'Delete the last digit') : null,
                                  tekrar: tus == 'sil',
                                  is_: () => s.bas(tus))),
                        ],
                      ])),
                    ],
                  ]),
          ),
          if (b) ...[
            const SizedBox(height: 12),
            Dugme(key: const Key('sifirla'), tur: Tur.uyari, simge: 'sifirla', yazi: t('Sıfırla', 'Reset'), boy: 54, is_: s.sifirlanir ? s.sifirla : null),
          ],
        ]),
      ),
    );
  }
}

class _Imlec extends StatefulWidget {
  const _Imlec();
  @override
  State<_Imlec> createState() => _ImlecState();
}

class _ImlecState extends State<_Imlec> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
      opacity: _c.drive(CurveTween(curve: const Interval(0.5, 0.5001))).drive(Tween(begin: 1.0, end: 0.0)),
      child: Container(width: 3, height: 34, decoration: BoxDecoration(color: context.r.accent, borderRadius: BorderRadius.circular(2))));
}

/// Sayı tuşları kapalıyken: telefonun kendi klavyesi.
class _Klavyeli extends StatefulWidget {
  final Tartim s;
  final double punto;
  const _Klavyeli(this.s, this.punto);
  @override
  State<_Klavyeli> createState() => _KlavyeliState();
}

class _KlavyeliState extends State<_Klavyeli> {
  late final _c = TextEditingController(text: widget.s.fiyat);
  @override
  void didUpdateWidget(_Klavyeli o) {
    super.didUpdateWidget(o);
    if (_c.text != widget.s.fiyat) _c.text = widget.s.fiyat; // ürün gitti, fiyat silindi
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
      controller: _c,
      textAlign: TextAlign.right,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [TextInputFormatter.withFunction((e, y) => Tartim.fiyatOlur(y.text) ? y : e)],
      onTap: () => _c.selection = TextSelection(baseOffset: 0, extentOffset: _c.text.length),
      onChanged: widget.s.fiyatYaz,
      style: yazi(widget.punto, 720, context.r.bright, aralik: -1.2, satir: 1.15),
      decoration: InputDecoration.collapsed(hintText: '0${virgul}00', hintStyle: yazi(widget.punto, 720, context.r.muted.withValues(alpha: 0.45), aralik: -1.2, satir: 1.15)));
}

class SonTartimlar extends StatelessWidget {
  final Is i;
  const SonTartimlar(this.i, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = context.r, l = i.tartim.liste, z = i.terazi;
    final canliNotu = z.model.canli;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(t('Son tartımlar', 'Last weighings'), maxLines: 1, overflow: TextOverflow.ellipsis, style: yazi(17, 700, r.bright, aralik: -0.2))),
            if (l.isNotEmpty) Text(t('${l.length} tartım', '${l.length}'), style: yazi(13, 500, r.muted)),
          ])),
      Expanded(
        child: l.isEmpty
            ? Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 290),
                        child: Column(children: [
                          Opacity(opacity: 0.5, child: Cizgi('terazi', r.muted, boy: 40)),
                          const SizedBox(height: 10),
                          Text(t('Ürünü tartıya koyun, kilo fiyatını önce ya da sonra yazın. Tutar kendiliğinden çıkar.', 'Put the product on the scale and type the price of a kilo, before or after. The amount appears by itself.'),
                              textAlign: TextAlign.center, style: yazi(13, 450, r.muted, satir: 1.4)),
                          if (z.durum == 'hazir' && !z.surekli && canliNotu != null)
                            Padding(padding: const EdgeInsets.only(top: 8), child: Text(t2(canliNotu), textAlign: TextAlign.center, style: yazi(12, 450, r.muted, satir: 1.4))),
                        ]))))
            : ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: l.length,
                findChildIndexCallback: (k) {
                  final n = l.indexWhere((s) => ValueKey(s.no) == k);
                  return n < 0 ? null : n;
                },
                itemBuilder: (_, n) => _SatirKarti(l[n], ilk: n == 0, i: i, key: ValueKey(l[n].no))),
      ),
    ]);
  }
}

class _SatirKarti extends StatelessWidget {
  final Satir s;
  final bool ilk;
  final Is i;
  const _SatirKarti(this.s, {super.key, required this.ilk, required this.i});
  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: ilk ? 0 : 1, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, -12 * (1 - v)), child: c)),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Material(
          color: ilk ? r.card : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: ilk ? r.line : Colors.transparent)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => i.terazi.kopyala(s.deger, s.birim),
            child: Row(children: [
              const SizedBox(width: 15),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${yaz(s.deger)} ${s.birim}${s.net ? '  NET' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: yazi(16.5, 660, r.bright)),
                    const SizedBox(height: 2),
                    Text('${s.saat}${s.kurus > 0 ? ' · ${paraYaz(s.kurus)}/kg' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: yazi(12, 450, r.muted)),
                  ]),
                ),
              ),
              if (s.tutar > 0) Text(paraYaz(s.tutar), style: yazi(16.5, 700, ilk ? r.accentText : r.bright)),
              IconButton(tooltip: t('Listeden sil', 'Remove from the list'), onPressed: () => i.tartim.sil(s), icon: Cizgi('kapat', r.muted, boy: 18)),
            ]),
          ),
        ),
      ),
    );
  }
}

class ListeAlti extends StatelessWidget {
  final Is i;
  final bool dik; // düğmeler alt alta
  final bool toplamDik;
  const ListeAlti(this.i, {super.key, required this.dik, this.toplamDik = false});
  @override
  Widget build(BuildContext context) {
    final r = context.r, dolu = i.tartim.liste.isNotEmpty, toplam = i.tartim.toplam;
    final etiket = Text(t('Toplam tutar', 'Grand total'), style: yazi(14, 600, r.muted));
    final sayi = FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(paraYaz(toplam), key: const Key('toplam'), style: yazi(34, 720, r.bright, aralik: -1, satir: 1.15)));
    final yazdir = Dugme(simge: 'yazici', yazi: t('Yazdır', 'Print'), punto: 16, boy: 54, is_: dolu ? i.yazdir : null);
    final temizle = Dugme(key: const Key('temizle'), tur: Tur.uyari, simge: 'cop', yazi: t('Listeyi sıfırla', 'Reset the list'), punto: 16, boy: 54, is_: dolu ? i.tartim.temizle : null);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (toplam > 0 || toplamDik) ...[ // tuşların altında hep durur: ilk tutarla tuşlar yerinden oynamasın
        Kutu(
            yaricap: 22,
            ic: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: dik || toplamDik
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [etiket, SizedBox(height: 42, child: sayi)])
                : Row(children: [etiket, const SizedBox(width: 12), Expanded(child: SizedBox(height: 42, child: sayi))])),
        const SizedBox(height: 10),
      ],
      if (dik) ...[yazdir, const SizedBox(height: 9), temizle] else Row(children: [Expanded(child: yazdir), const SizedBox(width: 9), Expanded(child: temizle)]),
    ]);
  }
}

/// Küçük pencere: satış uygulamasının üstünde. Tart, Android'in pencere düğmesidir.
class KucukPencere extends StatelessWidget {
  final Is i;
  const KucukPencere(this.i, {super.key});
  @override
  Widget build(BuildContext context) {
    final z = i.terazi, r = context.r;
    final bagli = z.durum == 'hazir' || z.durum == '';
    return ColoredBox(
      color: r.card,
      child: Center(
        child: FittedBox(
          child: Container(
            width: 240,
            height: 120,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: z.agirlik.isEmpty ? '–' : yaz(z.agirlik), style: yazi(50, 720, z.agirlik.isEmpty ? r.muted : r.bright, aralik: -1.8, satir: 1.1)),
                    TextSpan(text: ' ${z.agirlik.isEmpty ? 'kg' : z.birim}', style: yazi(20, 600, r.muted)),
                  ])),
                ),
              ),
              SizedBox(
                height: 28,
                child: Row(children: [
                  if (bagli) ...durumHaplari(z, r).take(1) else Hap(t('Bağlantı yok', 'No connection'), r.yellow, r.yellowSoft),
                  const SizedBox(width: 8),
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(i.tartim.tutar > 0 ? paraYaz(i.tartim.tutar) : '', style: yazi(18, 700, r.accentText)))),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
