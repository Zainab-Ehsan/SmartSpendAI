import 'package:intl/intl.dart';

class DateFormatter {
  static String readableDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String monthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }
}