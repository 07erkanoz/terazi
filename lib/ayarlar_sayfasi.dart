import 'package:flutter/material.dart';

import 'cekirdek/model.dart';
import 'metin.dart';
import 'parcalar.dart';
import 'tartim_sayfasi.dart';
import 'tema.dart';

class AyarlarSayfasi extends StatelessWidget {
  final Is i;
  const AyarlarSayfasi(this.i, {super.key});

  @override
  Widget build(BuildContext context) {
    final a = i.ayar, z = i.terazi, m = z.model, r = context.r;
    final oto = t('Otomatik', 'Automatic');
    final hizlar = {...m.hizlar, a.hiz}.toList()..sort();
    final kartlar = [
      _Kart('usb', t('Bağlantı', 'Connection'), [
        _Satir(t('Terazi', 'Scale'),
            a.model != null ? t('Buradaki ayarlar bu teraziye göre', "The settings here are this scale's")
                : z.durum == 'hazir' ? t('Tanındı: ${t2(m.ad)}', 'Recognised: ${t2(m.ad)}')
                : t('Takılınca kendiliğinden tanınır', 'Recognised when it is plugged in'),
            _Secim<String?>(a.model?.id, {null: oto, for (final x in modeller) x.id: t2(x.ad)}, (v) => a.yaz('model', v))),
        _Satir(t('Port', 'Port'),
            z.durum == 'cok' ? t('Birden çok aygıt terazi olabilir, sizinkini seçin', 'More than one may be a scale: choose yours')
                : z.portlar.isNotEmpty ? t('Terazi takılı', 'The scale is plugged in')
                : t('Takılı terazi yok', 'No scale is plugged in'),
            _Secim<String?>(a.port, {null: oto, if (a.port != null) a.port: a.port!, for (final p in z.portlar) p.kimlik: p.ad}, (v) => a.yaz('port', v))),
        _Satir(t('Hız', 'Speed'), t2(m.hizNotu), _Secim<int>(a.hiz, {for (final h in hizlar) h: '$h'}, (v) => a.yaz('hiz', v))),
        _Satir(t('Terazinin kapasitesi', "The scale's capacity"), t('Göstergenin sonu', 'The end of the dial'),
            m.kapasiteler.length > 3
                ? _Secim<int>(z.kapasite, {for (final k in m.kapasiteler) k: '$k kg'}, (v) => a.yaz('kapasite', v))
                : _Parcali(z.kapasite, m.kapasiteler, 'kg', (v) => a.yaz('kapasite', v))),
      ]),
      _Kart('kopya', t('Tartınca', 'After weighing'), [
        _Satir(t('Kendiliğinden kopyala', 'Copy by itself'), t('Satış uygulamasına yapıştırmak için', 'To paste it into the sales app'), _Anahtar(a.otoKopya, (v) => a.yaz('otoKopya', v))),
        _Satir(t('Birimiyle kopyala', 'Copy with its unit'), t('“1,235” yerine “1,235 kg”', '“1.235 kg” instead of “1.235”'), _Anahtar(a.birimle, (v) => a.yaz('birimle', v))),
        _Satir(t('Dokunmatik sayı tuşları', 'Touch number keys'), t('Kapalıyken telefonun klavyesi açılır', "When off, the phone's keyboard opens"), _Anahtar(a.tuslar, (v) => a.yaz('tuslar', v))),
      ]),
      _Kart('ayar', t('Terazinin kendi ayarları', "The scale's own settings"), [
        Padding(padding: const EdgeInsets.only(top: 4, bottom: 10), child: Text(t2(m.menu), style: yazi(12.5, 450, r.muted, satir: 1.45))),
        for (final (no, is_) in m.ayarlar)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(children: [
                Container(
                    constraints: const BoxConstraints(minWidth: 46),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: r.soft, borderRadius: BorderRadius.circular(8)),
                    child: Text(no, style: yazi(12.5, 700, r.accentText))),
                const SizedBox(width: 12),
                Expanded(child: Text(t2(is_), style: yazi(13, 450, r.fg, satir: 1.35))),
              ])),
      ]),
      _Kart('yazici', t('Fiş', 'Receipt'), [
        _Satir(t('Rulo eni', 'Roll width'), t("Yazdır, Android'in yazdırma ekranını açar", "Print opens Android's print screen"), _Parcali(a.fisEni, const [58, 80], 'mm', (v) => a.yaz('fisEni', v))),
        Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t('Fişin başlığı', "The slip's heading"), style: yazi(14, 600, r.bright)),
              const SizedBox(height: 8),
              TextFormField(
                  initialValue: a.fisBaslik,
                  maxLength: 60,
                  onChanged: (v) => a.yaz('fisBaslik', v),
                  style: yazi(14, 500, r.bright),
                  decoration: InputDecoration(
                      isDense: true,
                      counterText: '',
                      filled: true,
                      fillColor: r.card2,
                      hintText: t('Örneğin dükkânınızın adı; boş kalabilir', "Your shop's name, for example; it may stay empty"),
                      hintStyle: yazi(13, 450, r.muted),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: r.line)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: r.accent, width: 1.5)))),
            ])),
      ]),
    ];
    return LayoutBuilder(builder: (_, k) {
      Widget sutun(List<Widget> l) => Column(children: [for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 14), child: x)]);
      return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          clipBehavior: Clip.none,
          child: k.maxWidth < 640
              ? sutun(kartlar)
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: sutun([kartlar[0], kartlar[2]])),
                  const SizedBox(width: 16),
                  Expanded(child: sutun([kartlar[1], kartlar[3]])),
                ]));
    });
  }
}

class _Kart extends StatelessWidget {
  final String simge, baslik;
  final List<Widget> icerik;
  const _Kart(this.simge, this.baslik, this.icerik);
  @override
  Widget build(BuildContext context) => Kutu(
      yaricap: 24,
      ic: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Cizgi(simge, context.r.accentText, boy: 18), const SizedBox(width: 9), Expanded(child: Text(baslik, style: yazi(15, 700, context.r.bright)))]),
        const SizedBox(height: 4),
        for (final (n, w) in icerik.indexed) ...[if (n > 0) Divider(height: 1, thickness: 1, color: context.r.line), w],
      ]));
}

class _Satir extends StatelessWidget {
  final String ad, alt;
  final Widget sag;
  const _Satir(this.ad, this.alt, this.sag);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: MergeSemantics(
          child: Row(children: [
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ad, style: yazi(14, 600, context.r.bright)),
          const SizedBox(height: 2),
          Text(alt, style: yazi(12, 450, context.r.muted, satir: 1.35)),
        ])),
        const SizedBox(width: 12),
        sag,
      ])));
}

class _Anahtar extends StatelessWidget {
  final bool acik;
  final ValueChanged<bool> degis;
  const _Anahtar(this.acik, this.degis);
  @override
  Widget build(BuildContext context) => Switch(
      value: acik,
      onChanged: degis,
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      thumbIcon: const WidgetStatePropertyAll(Icon(null)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      activeTrackColor: context.r.accent,
      inactiveTrackColor: context.r.gece ? const Color(0xff353244) : const Color(0xffd6d1e4));
}

class _Secim<T> extends StatelessWidget {
  final T secili;
  final Map<T, String> secenekler;
  final ValueChanged<T> sec;
  const _Secim(this.secili, this.secenekler, this.sec);
  @override
  Widget build(BuildContext context) {
    final r = context.r;
    // null da bir seçenektir; menü onu "vazgeçildi" sayardı, bu yüzden sırası taşınır
    final l = secenekler.entries.toList();
    return PopupMenuButton<int>(
      tooltip: '',
      color: r.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: r.line)),
      onSelected: (n) => sec(l[n].key),
      itemBuilder: (_) => [
        for (final (n, e) in l.indexed)
          PopupMenuItem(
              value: n,
              child: Row(children: [
                Expanded(child: Text(e.value, style: yazi(14, e.key == secili ? 650 : 500, e.key == secili ? r.accentText : r.fg))),
                if (e.key == secili) Cizgi('tik', r.accentText, boy: 18),
              ])),
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
        decoration: BoxDecoration(color: r.card2, borderRadius: BorderRadius.circular(12), border: Border.all(color: r.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 120), child: Text(secenekler[secili] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: yazi(13, 600, r.fg))),
          const SizedBox(width: 4),
          Cizgi('asagi', r.muted, boy: 17),
        ]),
      ),
    );
  }
}

class _Parcali extends StatelessWidget {
  final int secili;
  final List<int> secenekler;
  final String birim;
  final ValueChanged<int> sec;
  const _Parcali(this.secili, this.secenekler, this.birim, this.sec);
  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: r.card2, borderRadius: BorderRadius.circular(13), border: Border.all(color: r.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final v in secenekler)
            Semantics(
                button: true,
                selected: v == secili,
                child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => sec(v),
                    child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: v == secili ? (r.gece ? r.soft : r.card) : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                        child: Text(v == secenekler.last ? '$v $birim' : '$v', style: yazi(13, 600, v == secili ? r.bright : r.muted))))),
        ]));
  }
}
