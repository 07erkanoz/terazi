import 'package:flutter/material.dart';

/// LifeOS "Cachy Gün / Gece" renkleri; açık ya da koyu, telefonun temasıdır.
class Renk extends ThemeExtension<Renk> {
  final bool gece;
  final Color app, card, card2, line, fg, bright, muted, accent, accentText, soft, red, redSoft, green, greenSoft, yellow, yellowSoft;
  final List<Color> tutar;
  const Renk._({required this.gece, required this.app, required this.card, required this.card2, required this.line, required this.fg,
      required this.bright, required this.muted, required this.accent, required this.accentText, required this.soft, required this.red,
      required this.redSoft, required this.green, required this.greenSoft, required this.yellow, required this.yellowSoft, required this.tutar});

  static const gunduz = Renk._(gece: false, app: Color(0xfffbfaff), card: Color(0xffffffff), card2: Color(0xfff6f4fb), line: Color(0xffe3dfee),
      fg: Color(0xff24222e), bright: Color(0xff15131c), muted: Color(0xff6e6a82), accent: Color(0xff7a55d6), accentText: Color(0xff6d48c9),
      soft: Color(0xffefe9fd), red: Color(0xffc2455a), redSoft: Color(0xfffbe9ec), green: Color(0xff4f7a32), greenSoft: Color(0xffebf3e4),
      yellow: Color(0xff94701c), yellowSoft: Color(0xfffbf2df), tutar: [Color(0xff6845b8), Color(0xff7a55d6), Color(0xff8a66e6)]);
  static const karanlik = Renk._(gece: true, app: Color(0xff0d0d12), card: Color(0xff16151e), card2: Color(0xff1c1a26), line: Color(0xff24222f),
      fg: Color(0xffd8d6e4), bright: Color(0xfff2f0fa), muted: Color(0xff8a879e), accent: Color(0xff926ee4), accentText: Color(0xffa98cf0),
      soft: Color(0xff231d36), red: Color(0xffd16d7e), redSoft: Color(0xff3a1f27), green: Color(0xffa3be8c), greenSoft: Color(0xff1f2a1c),
      yellow: Color(0xffd9b87c), yellowSoft: Color(0xff33291a), tutar: [Color(0xff6a4db0), Color(0xff7f5dcc), Color(0xff8d6ad9)]);

  @override
  Renk copyWith() => this;
  @override
  Renk lerp(Renk? o, double t) => o == null || t < 0.5 ? this : o;

  ThemeData get tema => ThemeData(
        brightness: gece ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: gece ? Brightness.dark : Brightness.light)
            .copyWith(primary: accent, surface: card, onSurface: fg),
        scaffoldBackgroundColor: app,
        fontFamily: 'Inter',
        splashFactory: InkSparkle.splashFactory,
        extensions: [this],
      );
}

extension RenkOku on BuildContext {
  Renk get r => Theme.of(this).extension<Renk>()!;
}

/// Inter'in değişken ağırlığı ve eşit enli rakamları.
TextStyle yazi(double boy, int kalin, Color renk, {double? aralik, double? satir}) => TextStyle(
    fontFamily: 'Inter',
    fontSize: boy,
    fontWeight: FontWeight.values[(kalin / 100).round().clamp(1, 9) - 1],
    fontVariations: [FontVariation('wght', kalin.toDouble())],
    fontFeatures: const [FontFeature.tabularFigures()],
    color: renk,
    letterSpacing: aralik ?? 0,
    height: satir);
