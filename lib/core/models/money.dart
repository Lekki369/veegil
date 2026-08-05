import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

class Money extends Equatable {
  final int minorUnits; // Stored in kobo/cents

  const Money(this.minorUnits);

  /// Cached NumberFormat instances keyed by currency code.
  static final Map<String, NumberFormat> _formatCache = {};

  factory Money.fromDouble(double amount) {
    return Money((amount * 100).round());
  }

  double get asDouble => minorUnits / 100;

  String formatted({String currencyCode = 'NGN'}) {
    final format = _formatCache.putIfAbsent(
      currencyCode,
      () => NumberFormat.simpleCurrency(name: currencyCode, decimalDigits: 2),
    );
    return format.format(asDouble);
  }

  @override
  List<Object?> get props => [minorUnits];
}
