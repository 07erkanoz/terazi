import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'metin.dart';
import 'tartim.dart';

/// Son tartımların fişi (fis.cpp'nin düzeni): rulo eninde, satırları kadar uzun tek sayfa. Yazıcı ya siyah basar ya hiç:
/// gri ve ince çizgi yok.
Future<Uint8List> fisPdf(List<Satir> liste, String baslik, int en, {DateTime? zaman}) async {
  final yari = pw.Font.ttf(await rootBundle.load('fonts/Inter-SemiBold.ttf'));
  final kalin = pw.Font.ttf(await rootBundle.load('fonts/Inter-ExtraBold.ttf'));
  final dil = turkce ? 'tr' : 'en';
  await initializeDateFormatting(dil);
  final k = en < 60 ? 0.84 : 1.0;
  const mm = PdfPageFormat.mm;
  pw.TextStyle s(double boy, [bool agir = false]) => pw.TextStyle(font: agir ? kalin : yari, fontSize: boy * k * mm);
  pw.Widget cizgi() => pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 1.2 * k * mm), child: pw.Divider(height: 0.4 * mm, thickness: 0.4 * mm, borderStyle: pw.BorderStyle.dashed));
  pw.Widget ikili(String a, pw.TextStyle sa, String b, pw.TextStyle sb) => pw.Padding(
      padding: pw.EdgeInsets.only(bottom: 0.9 * k * mm),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [pw.Expanded(child: pw.Text(a, style: sa)), pw.SizedBox(width: 1.5 * mm), pw.Text(b, style: sb)]));
  final toplam = liste.fold(0, (t, x) => t + x.tutar);
  final belge = pw.Document(title: t('LifeOS Terazi', 'LifeOS Scale'));
  // başlığın yanlarında yazıcının basamadığı pay: 58'de 48, 80'de 72 mm basılır
  belge.addPage(pw.Page(
      pageFormat: PdfPageFormat(en * mm, double.infinity, marginLeft: (en < 60 ? 5 : 4) * mm, marginRight: (en < 60 ? 5 : 4) * mm, marginTop: 2 * mm, marginBottom: 3 * mm),
      build: (_) => pw.Column(mainAxisSize: pw.MainAxisSize.min, crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
            if (baslik.trim().isNotEmpty) pw.Text(baslik.trim(), style: s(5.2, true), textAlign: pw.TextAlign.center),
            pw.Text(DateFormat.yMd(dil).add_Hm().format(zaman ?? DateTime.now()), style: s(3.3), textAlign: pw.TextAlign.center),
            cizgi(),
            for (final x in liste.reversed)
              ikili('${yaz(x.deger)} ${x.birim}${x.net ? ' NET' : ''}${x.kurus > 0 ? ' × ${paraYaz(x.kurus)}' : ''}', s(3.6), x.tutar > 0 ? paraYaz(x.tutar) : '', s(3.9, true)),
            if (toplam > 0) ...[cizgi(), ikili(t('Toplam tutar', 'Grand total'), s(4.2, true), paraYaz(toplam), s(6.2, true))],
            cizgi(),
            pw.Text(t('Mali değeri yoktur', 'Not a fiscal receipt'), style: s(3), textAlign: pw.TextAlign.center),
          ])));
  return belge.save();
}

Future<void> fisYazdir(List<Satir> liste, String baslik, int en) async {
  final b = await fisPdf(liste, baslik, en);
  await Printing.layoutPdf(name: t('Terazi fişi', 'Scale receipt'), dynamicLayout: false, onLayout: (_) => b);
}
