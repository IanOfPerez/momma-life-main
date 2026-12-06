import 'package:intl/intl.dart';

/// Shared formatting helpers used across the admin web screens.
class Formatters {
  Formatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    symbol: '₱',
    decimalDigits: 2,
  );

  /// Formats [value] as PHP currency, e.g. `₱1,200.00`.
  static String currency(num value) => _currency.format(value);
}