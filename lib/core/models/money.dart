import 'package:intl/intl.dart';

class Money {
  final int minorUnits; // Stored in kobo/cents
  
  const Money(this.minorUnits);

  factory Money.fromDouble(double amount) {
    return Money((amount * 100).round());
  }

  double get asDouble => minorUnits / 100;

  String formatted({String currencyCode = 'NGN'}) {
    final format = NumberFormat.simpleCurrency(name: currencyCode, decimalDigits: 2);
    return format.format(asDouble);
  }
}
