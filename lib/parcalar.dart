import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'tema.dart';

const _cizgiler = {
  'terazi': '<path d="M5 9h14l1.5 11h-17zM4 5h16M12 5v4M9 15a3 3 0 0 1 6 0"/>',
  'kopya': '<rect x="9" y="9" width="11" height="11" rx="3"/><path d="M5 15V6a2 2 0 0 1 2-2h8"/>',
  'tik': '<path d="m5 12.5 4.5 4.5L19 7.5"/>',
  'usb': '<path d="M12 3v14M9 6l3-3 3 3M7 11v2l5 3 5-4V9"/><circle cx="12" cy="19" r="2"/>',
  'tart': '<path d="M12 4v11M7.5 11l4.5 4.5 4.5-4.5M5 20h14"/>',
  'ayar': '<path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/>',
  'pencere': '<rect x="3.5" y="5" width="17" height="14" rx="3"/><rect x="11.5" y="11" width="6" height="5" rx="1.2"/>',
  'asagi': '<path d="m7 10 5 5 5-5"/>',
  'sifirla': '<path d="M4 5v5h5M4.6 10A8 8 0 1 1 4 13.5"/>',
  'sil': '<path d="M9 6h10a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H9l-6-6zM12 10l4 4M16 10l-4 4"/>',
  'yazici': '<path d="M7 9V4h10v5M7 17H5a1.5 1.5 0 0 1-1.5-1.5v-5A1.5 1.5 0 0 1 5 9h14a1.5 1.5 0 0 1 1.5 1.5v5A1.5 1.5 0 0 1 19 17h-2M7 14h10v6H7z"/>',
  'cop': '<path d="M5 7h14M10 4h4M7 7l1 13h8l1-13M10.5 11v5M13.5 11v5"/>',
  'kapat': '<path d="m7 7 10 10M17 7 7 17"/>',
  'liste': '<path d="M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01"/>',
};

class Cizgi extends StatelessWidget {
  final String ad;
  final Color renk;
  final double boy;
  const Cizgi(this.ad, this.renk, {super.key, this.boy = 20});
  @override
  Widget build(BuildContext context) => SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${_cizgiler[ad]}</svg>',
      width: boy, height: boy, colorFilter: ColorFilter.mode(renk, BlendMode.srcIn), excludeFromSemantics: true);
}

/// Kart: yuvarlak köşe ve yumuşak gölge; gölgenin görünmediği gecede ince çizgi.
class Kutu extends StatelessWidget {
  final Widget child;
  final double yaricap;
  final EdgeInsets ic;
  const Kutu({super.key, required this.child, this.yaricap = 28, this.ic = EdgeInsets.zero});
  @override
  Widget build(BuildContext context) => Container(
      padding: ic,
      decoration: BoxDecoration(
          color: context.r.card,
          borderRadius: BorderRadius.circular(yaricap),
          border: context.r.gece ? Border.all(color: context.r.line) : null,
          boxShadow: [golge(context.r)]),
      child: child);
}

BoxShadow golge(Renk r) => BoxShadow(color: r.gece ? const Color(0x59000000) : const Color(0x14120d30), blurRadius: 28, offset: const Offset(0, 9));

enum Tur { ana, koyu, duz, uyari, tus }

class Dugme extends StatefulWidget {
  final String? yazi, simge;
  final String? aciklama;
  final Tur tur;
  final double punto, yaricap;
  final double? boy, en;
  final VoidCallback? is_;
  final bool tekrar; // basılı tutunca yineler
  const Dugme({super.key, this.yazi, this.simge, this.aciklama, this.tur = Tur.duz, this.punto = 17, this.yaricap = 20, this.boy, this.en, this.is_, this.tekrar = false});
  @override
  State<Dugme> createState() => _DugmeState();
}

class _DugmeState extends State<Dugme> {
  bool _basili = false;
  int _nesil = 0;

  void _bas(bool b) {
    setState(() => _basili = b);
    final n = ++_nesil;
    if (b && widget.tekrar) _yinele(n);
  }

  Future<void> _yinele(int n) async {
    await Future<void>.delayed(const Duration(milliseconds: 420));
    while (mounted && n == _nesil && _basili && widget.is_ != null) {
      widget.is_!();
      await Future<void>.delayed(const Duration(milliseconds: 70));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r, w = widget;
    final acik = w.is_ != null;
    final (zemin, murekkep) = switch (w.tur) {
      Tur.ana => (r.gece ? const Color(0xff7f5dcc) : r.accent, Colors.white),
      Tur.koyu => (r.bright, r.card),
      Tur.uyari => (r.redSoft, r.red),
      Tur.duz => (r.card, r.fg),
      Tur.tus => (r.card2, r.fg),
    };
    return Semantics(
      button: true,
      enabled: acik,
      label: w.yazi ?? w.aciklama,
      excludeSemantics: true,
      onTap: w.is_,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: acik ? (_) => _bas(true) : null,
        onTapUp: acik ? (_) => _bas(false) : null,
        onTapCancel: acik ? () => _bas(false) : null,
        onTap: acik
            ? () {
                HapticFeedback.lightImpact();
                w.is_!();
              }
            : null,
        child: AnimatedScale(
          scale: _basili ? 0.955 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: acik ? 1 : 0.45,
            duration: const Duration(milliseconds: 180),
            child: AnimatedContainer(
              duration: Duration(milliseconds: _basili ? 40 : 220),
              height: w.boy,
              width: w.en,
              padding: EdgeInsets.symmetric(horizontal: w.en == null && w.yazi != null && w.tur != Tur.tus ? 14 : 0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _basili ? (w.tur == Tur.tus || w.tur == Tur.duz ? r.soft : Color.lerp(zemin, r.muted, 0.18)) : zemin,
                borderRadius: BorderRadius.circular(w.yaricap),
                border: w.tur == Tur.duz && r.gece ? Border.all(color: r.line) : null,
                boxShadow: w.tur == Tur.duz && !r.gece ? [golge(r)] : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (w.simge != null) Cizgi(w.simge!, murekkep, boy: w.punto > 22 ? 27 : 21),
                  if (w.simge != null && w.yazi != null) const SizedBox(width: 9),
                  if (w.yazi != null) Text(w.yazi!, maxLines: 1, style: yazi(w.punto, 600, murekkep)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Hap extends StatelessWidget {
  final String metin;
  final Color renk, zemin;
  final String? simge;
  const Hap(this.metin, this.renk, this.zemin, {super.key, this.simge});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (simge != null) ...[Cizgi(simge!, renk, boy: 14), const SizedBox(width: 6)],
        Text(metin, maxLines: 1, style: yazi(12.5, 600, renk)),
      ]));
}

/// Gösterge: 240°'lik yay, otuz çizgi ve tartının ne kadar dolu olduğu. 410 × 330'luk kâğıda çizilir.
class Ibre extends StatelessWidget {
  final double oran;
  final int son;
  final Widget child;
  const Ibre({super.key, required this.oran, required this.son, required this.child});
  @override
  Widget build(BuildContext context) => FittedBox(
        child: SizedBox(
          width: 410,
          height: 330,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: oran.clamp(0, 1).toDouble()),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            builder: (c, v, cocuk) => CustomPaint(painter: _IbreCizim(v, c.r), child: cocuk),
            child: Stack(children: [
              Positioned.fill(child: child),
              Positioned(left: 41, top: 303, width: 60, child: Text('0', textAlign: TextAlign.center, style: yazi(13, 500, context.r.muted))),
              Positioned(left: 299, top: 303, width: 80, child: Text('$son kg', textAlign: TextAlign.center, style: yazi(13, 500, context.r.muted))),
            ]),
          ),
        ),
      );
}

class _IbreCizim extends CustomPainter {
  final double v;
  final Renk r;
  _IbreCizim(this.v, this.r);
  static const _m = Offset(205, 196);
  static const _y = 172.0;
  Offset _nokta(double aci, double yari) => _m + Offset.fromDirection(aci * math.pi / 180, yari);

  @override
  void paint(Canvas c, Size s) {
    final daire = Rect.fromCircle(center: _m, radius: _y);
    void yay(double t, Paint p) => c.drawArc(daire, 150 * math.pi / 180, 240 * t * math.pi / 180, false, p..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);
    yay(1, Paint()..color = r.soft..strokeWidth = 15);
    final cizgi = Paint()..strokeWidth = 1.7..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 30; i++) {
      final uzun = i % 5 == 0;
      cizgi.color = r.muted.withValues(alpha: uzun ? 0.6 : 0.28);
      c.drawLine(_nokta(150 + 8.0 * i, uzun ? 142 : 147), _nokta(150 + 8.0 * i, 153.5), cizgi);
    }
    if (v > 0.001) {
      yay(v, Paint()..color = r.accent.withValues(alpha: 0.16)..strokeWidth = 30);
      yay(v, Paint()
        ..strokeWidth = 15
        ..shader = LinearGradient(colors: [const Color(0xffb79cf7), r.accent]).createShader(Rect.fromLTRB(33, 0, v > 0.5 ? 377 : 90, 330)));
    }
    final u = _nokta(150 + 240 * v, _y);
    c.drawCircle(u, 14.5, Paint()..color = r.accent);
    c.drawCircle(u, 9.5, Paint()..color = r.card);
  }

  @override
  bool shouldRepaint(_IbreCizim o) => o.v != v || o.r != r;
}
