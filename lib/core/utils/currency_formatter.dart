import 'package:intl/intl.dart';

class CurrencyFormatter {
  static String format(
    double amount, {
    String symbol = 'PKR',
  }) {
    final formatter = NumberFormat.currency(
      symbol: '$symbol ',
      decimalDigits: 0,
    );

    return formatter.format(amount);
  }
}