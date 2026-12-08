import 'package:intl/intl.dart';

class Formatters {
  /// Formatea un número como moneda guatemalteca
  static String currency(double value) {
    final formatter = NumberFormat.currency(
      symbol: 'Q',
      decimalDigits: 2,
      locale: 'es_GT',
    );
    return formatter.format(value);
  }

  /// Formatea una fecha
  static String date(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Formatea una fecha con hora
  static String dateTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  /// Formatea solo la hora
  static String time(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('HH:mm').format(date);
  }

  /// Formatea un número con separador de miles
  static String number(num value) {
    final formatter = NumberFormat('#,##0', 'es_GT');
    return formatter.format(value);
  }

  /// Formatea un número con decimales
  static String decimal(num value, {int decimals = 2}) {
    final formatter = NumberFormat('#,##0.${'0' * decimals}', 'es_GT');
    return formatter.format(value);
  }

  /// Convierte una fecha string del backend a DateTime
  static DateTime? parseDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return null;
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      return null;
    }
  }

  /// Formatea un teléfono
  static String phone(String? phone) {
    if (phone == null || phone.isEmpty) return '-';
    // Formato: +502 1234-5678
    if (phone.length >= 8) {
      return '${phone.substring(0, 4)}-${phone.substring(4)}';
    }
    return phone;
  }

  /// Capitaliza la primera letra
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  /// Trunca un texto
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}
