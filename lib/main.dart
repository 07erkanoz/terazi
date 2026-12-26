import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayar.dart';
import 'ayarlar_sayfasi.dart';
import 'fis.dart';
import 'metin.dart';
import 'parcalar.dart';
import 'tartim.dart';
import 'tartim_sayfasi.dart';
import 'tema.dart';
import 'terazi.dart';
import 'usb.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter'], await rootBundle.loadString('fonts/Inter-LICENSE.txt'));
  });
  runApp(Uygulama(AndroidUsb(), Ayar(await SharedPreferences.getInstance())));
}

class Uygulama extends StatelessWidget {
  final Usb usb;
  final Ayar ayar;
  const Uygulama(this.usb, this.ayar, {super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
      onGenerateTitle: (_) => t('LifeOS Terazi', 'LifeOS Scale'),
      debugShowCheckedModeBanner: false,
      theme: Renk.gunduz.tema,
      darkTheme: Renk.karanlik.tema,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('tr'), Locale('en')],
      localeResolutionCallback: (_, _) => Locale(turkce ? 'tr' : 'en'),
      builder: (c, w) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: w!),
      home: Ana(usb, ayar));
}

class Ana extends StatefulWidget {
  final Usb usb;
  final Ayar ayar;
  const Ana(this.usb, this.ayar, {super.key});
  @override
  State<Ana> createState() => _AnaState();
}

class _AnaState extends State<Ana> {
  late final terazi = Terazi(widget.usb, widget.ayar);
  late final tartim = Tartim(terazi);
  final _odak = FocusNode();
  int _sekme = 0; // 0 tartım, 1 liste (yalnız dar ekran), 2 ayarlar
  bool _ekranAcik = false, _basiyor = false;

  @override
  void initState() {
    super.initState();
    tartim.addListener(_ekran);
    terazi.kopyalandi = (y) => _soyle(t('Kopyalandı: $y', 'Copied: $y'), iyi: true);
  }

  /// Terazi bağlıyken ekran kararmaz.
  void _ekran() {
    if (terazi.bagli == _ekranAcik) return;
    _ekranAcik = terazi.bagli;
    widget.usb.ekranAcik(_ekranAcik);
  }

  @override
  void dispose() {
    tartim.dispose();
    terazi.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _soyle(String yazi_, {bool iyi = false}) {
    if (!mounted) return;
    final r = context.r;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          duration: Duration(milliseconds: iyi ? 1800 : 6000),
          backgroundColor: iyi ? r.greenSoft : r.yellowSoft,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: r.line)),
          content: Text(yazi_, style: yazi(13.5, 550, iyi ? r.green : r.yellow))));
  }

  Future<void> _kucult() async {
    if (!await widget.usb.kucult()) {
      _soyle(t('Küçük pencere açılamadı. Android ayarlarında bu uygulama için "Resim içinde resim" izni açık olmalı.', 'The small window could not be opened. "Picture-in-picture" must be allowed for this app in Android settings.'));
    }
  }

  Future<void> _yazdir() async {
    if (_basiyor) return;
    _basiyor = true;
    try {
      await fisYazdir(List.of(tartim.liste), widget.ayar.fisBaslik, widget.ayar.fisEni);
    } catch (e) {
      _soyle(t('Yazdırılamadı: $e', 'It could not be printed: $e'));
    } finally {
      _basiyor = false;
    }
  }

  void _git(int s) => setState(() => _sekme = s);

  /// Takılı bir gerçek klavye: sayılar fiyata yazar, boşluk ve Enter tartar.
  KeyEventResult _tus(FocusNode n, KeyEvent e) {
    if (e is KeyUpEvent || _sekme == 2 || !n.hasPrimaryFocus) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      if (e is KeyDownEvent) terazi.tart();
      return KeyEventResult.handled;
    }
    final tus = k == LogicalKeyboardKey.backspace ? 'sil' : e.character == '.' ? ',' : e.character ?? '';
    if (!RegExp(r'^([0-9,]|sil)$').hasMatch(tus)) return KeyEventResult.ignored;
    tartim.bas(tus);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final i = Is(terazi, tartim, widget.ayar, kucult: _kucult, yazdir: _yazdir, ayarlar: () => _git(2));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (r.gece ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false),
      child: PopScope(
        canPop: _sekme == 0,
        onPopInvokedWithResult: (oldu, _) => oldu ? null : _git(0),
        child: Focus(
          focusNode: _odak,
          autofocus: true,
          onKeyEvent: _tus,
          child: ListenableBuilder(
            listenable: Listenable.merge([tartim, widget.ayar]), // tartim, terazinin her değişimini de duyurur
            builder: (context, _) {
              if (terazi.kucuk) return Scaffold(backgroundColor: r.card, body: KucukPencere(i));
              return LayoutBuilder(builder: (context, k) {
                final dar = k.maxWidth < 600;
                final sekme = !dar && _sekme == 1 ? 0 : _sekme;
                final yan = dar ? 14.0 : 20.0;
                return Scaffold(
                  resizeToAvoidBottomInset: sekme == 2 || !widget.ayar.tuslar,
                  body: SafeArea(
                    bottom: !dar,
                    child: Column(children: [
                      Padding(padding: EdgeInsets.fromLTRB(yan, dar ? 6 : 12, yan, dar ? 10 : 14), child: _baslik(r, dar, sekme)),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          layoutBuilder: (simdi, once) => Stack(fit: StackFit.expand, children: [...once, ?simdi]),
                          child: Padding(
                            key: ValueKey(sekme),
                            padding: EdgeInsets.fromLTRB(yan, 0, yan, dar ? 0 : 16),
                            child: switch (sekme) {
                              0 => TartimSayfasi(i),
                              1 => Column(children: [Expanded(child: SonTartimlar(i)), const SizedBox(height: 10), ListeAlti(i, dik: false), const SizedBox(height: 10)]),
                              _ => Align(alignment: Alignment.topCenter, child: AyarlarSayfasi(i)),
                            },
                          ),
                        ),
                      ),
                    ]),
                  ),
                  bottomNavigationBar: dar ? _altSekmeler(r, sekme) : null,
                );
              });
            },
          ),
        ),
      ),
    );
  }

  Widget _baslik(Renk r, bool dar, int sekme) {
    final bagli = terazi.bagli;
    return SizedBox(
      height: dar ? 38 : 44,
      child: Stack(alignment: Alignment.center, children: [
        Row(children: [
          Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xffa98cf0), Color(0xff7a55d6)])),
              child: const Cizgi('terazi', Colors.white, boy: 20)),
          const SizedBox(width: 10),
          Text(t('LifeOS Terazi', 'LifeOS Scale'), style: yazi(dar ? 16 : 17, 700, r.bright, aralik: -0.2)),
          const Spacer(),
          if (terazi.durum != '') ...[
            AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 16,
                height: 16,
                decoration: BoxDecoration(shape: BoxShape.circle, color: bagli ? r.green : r.yellow, border: Border.all(color: bagli ? r.greenSoft : r.yellowSoft, width: 4))),
            const SizedBox(width: 6),
            Text(bagli ? t('Bağlı', 'Connected') : terazi.durum == 'izin' ? t('İzin gerekli', 'Not allowed yet') : t('Terazi yok', 'No scale'), style: yazi(12.5, 500, r.muted)),
          ],
        ]),
        if (!dar)
          Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: r.card2, borderRadius: BorderRadius.circular(22), border: r.gece ? Border.all(color: r.line) : null),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (no, ad) in [(0, t('Tartım', 'Weighing')), (2, t('Ayarlar', 'Settings'))])
                  Semantics(
                      button: true,
                      selected: sekme == no,
                      child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _git(no),
                          child: AnimatedContainer(
                              key: Key('sekme$no'),
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 22),
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: sekme == no ? (r.gece ? r.soft : r.card) : Colors.transparent, borderRadius: BorderRadius.circular(18)),
                              child: Text(ad, style: yazi(14, sekme == no ? 600 : 500, sekme == no ? r.bright : r.muted))))),
              ])),
      ]),
    );
  }

  Widget _altSekmeler(Renk r, int sekme) {
    final n = tartim.liste.length;
    return Container(
      decoration: BoxDecoration(color: r.app, border: Border(top: BorderSide(color: r.line))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(children: [
            for (final (no, simge, ad) in [(0, 'terazi', t('Tartım', 'Weighing')), (1, 'liste', t('Liste', 'List')), (2, 'ayar', t('Ayarlar', 'Settings'))])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: sekme == no,
                  child: GestureDetector(
                    key: Key('sekme$no'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _git(no),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 3),
                            decoration: BoxDecoration(color: sekme == no ? r.soft : r.soft.withValues(alpha: 0), borderRadius: BorderRadius.circular(20)),
                            child: Cizgi(simge, sekme == no ? r.accentText : r.muted, boy: 22)),
                        if (no == 1 && n > 0)
                          Positioned(
                              left: 34,
                              top: -4,
                              child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(color: r.gece ? const Color(0xff7f5dcc) : r.accent, borderRadius: BorderRadius.circular(9)),
                                  child: Text('$n', style: yazi(10.5, 650, Colors.white)))),
                      ]),
                      const SizedBox(height: 3),
                      Text(ad, style: yazi(11.5, 600, sekme == no ? r.accentText : r.muted)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
