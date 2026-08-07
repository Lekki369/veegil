import '../../../core/models/money.dart';

enum AmountProblem { missing, notPositive, aboveLimit, aboveBalance }

class AmountValidation {
  const AmountValidation._();

  static const Money limit = Money(1000000000);

  static Money? parse(String text) {
    final amount = double.tryParse(text.replaceAll(',', ''));
    return amount == null ? null : Money.fromDouble(amount);
  }

  static AmountProblem? problemWith(Money? amount, {Money? available}) {
    if (amount == null || amount.minorUnits == 0) return AmountProblem.missing;
    if (amount.minorUnits < 0) return AmountProblem.notPositive;
    if (amount.minorUnits > limit.minorUnits) return AmountProblem.aboveLimit;
    if (available != null && amount.minorUnits > available.minorUnits) {
      return AmountProblem.aboveBalance;
    }
    return null;
  }

  static String? messageFor(AmountProblem? problem, {Money? available}) {
    switch (problem) {
      case null:
      case AmountProblem.missing:
        return null;
      case AmountProblem.notPositive:
        return 'Enter an amount greater than zero.';
      case AmountProblem.aboveLimit:
        return 'Enter ${limit.formatted()} or less.';
      case AmountProblem.aboveBalance:
        return available == null
            ? 'Amount exceeds your available balance.'
            : 'Exceeds your available balance of ${available.formatted()}.';
    }
  }
}
