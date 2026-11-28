import 'dart:math' as math;

import 'package:intl/intl.dart';

bool validCurrencyCode(String code) => RegExp(r'^[A-Z]{3}$').hasMatch(code);

String priceForEditing(int minor, String code) {
  final places = NumberFormat.simpleCurrency(name: code).decimalDigits ?? 2;
  final digits = minor.toString().padLeft(places + 1, '0');
  if (places == 0) return digits;
  final split = digits.length - places;
  return '${digits.substring(0, split)}.${digits.substring(split)}';
}

int? parseProviderPrice(String text, String code) {
  if (!validCurrencyCode(code)) return null;
  final amount = text.trim();
  if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(amount)) return null;
  final parts = amount.split(RegExp(r'[.,]'));
  final places = NumberFormat.simpleCurrency(name: code).decimalDigits ?? 2;
  final fraction = parts.length == 2 ? parts.last : '';
  if (fraction.length > places) return null;
  final minor = int.tryParse(parts.first + fraction.padRight(places, '0'));
  return minor != null && minor <= 2147483647 ? minor : null;
}

String formatProviderPrice(Map<String, dynamic> offer, String locale) {
  final f = NumberFormat.simpleCurrency(
    name: offer['currency'] as String? ?? 'GBP',
    locale: locale,
  );
  return f.format(
    (offer['rate_minor'] as int? ?? 0) / math.pow(10, f.decimalDigits ?? 2),
  );
}
