import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'cekirdek/model.dart';

/// Türkçe telefonda Türkçe, gerisinde İngilizce.
bool get turkce => dilSabit ?? WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr';
bool? dilSabit; // yalnız testler

String t(String tr, String en) => turkce ? tr : en;
String t2(IkiDil d) => turkce ? d.$1 : d.$2;

String get virgul => turkce ? ',' : '.';
String get para {
  if (turkce) return '₺';
  final s = NumberFormat.simpleCurrency(locale: WidgetsBinding.instance.platformDispatcher.locale.toString()).currencySymbol;
  return s.isEmpty ? '₺' : s;
}

/// "1.235" → "1,235"
String yaz(String sayi) => sayi.replaceAll('.', virgul);

final _tr = NumberFormat('#,##0.00', 'tr'), _en = NumberFormat('#,##0.00', 'en');

/// Kuruş → "1.056,69"
String tutarYaz(int kurus) => (turkce ? _tr : _en).format(kurus / 100);
String paraYaz(int kurus) => '${tutarYaz(kurus)} $para';
