import 'package:flutter/material.dart';

class FinancialColors extends ThemeExtension<FinancialColors> {
  const FinancialColors({
    required this.credit,
    required this.onCredit,
    required this.creditContainer,
    required this.debit,
    required this.onDebit,
    required this.debitContainer,
  });

  final Color credit;
  final Color onCredit;
  final Color creditContainer;
  final Color debit;
  final Color onDebit;
  final Color debitContainer;

  static const FinancialColors light = FinancialColors(
    credit: Color(0xFF186B3A),
    onCredit: Color(0xFFFFFFFF),
    creditContainer: Color(0xFFA6F4C5),
    debit: Color(0xFFB3261E),
    onDebit: Color(0xFFFFFFFF),
    debitContainer: Color(0xFFF9DEDC),
  );

  static const FinancialColors dark = FinancialColors(
    credit: Color(0xFF7BDBA0),
    onCredit: Color(0xFF00391C),
    creditContainer: Color(0xFF00522B),
    debit: Color(0xFFF2B8B5),
    onDebit: Color(0xFF601410),
    debitContainer: Color(0xFF8C1D18),
  );

  @override
  FinancialColors copyWith({
    Color? credit,
    Color? onCredit,
    Color? creditContainer,
    Color? debit,
    Color? onDebit,
    Color? debitContainer,
  }) {
    return FinancialColors(
      credit: credit ?? this.credit,
      onCredit: onCredit ?? this.onCredit,
      creditContainer: creditContainer ?? this.creditContainer,
      debit: debit ?? this.debit,
      onDebit: onDebit ?? this.onDebit,
      debitContainer: debitContainer ?? this.debitContainer,
    );
  }

  @override
  FinancialColors lerp(ThemeExtension<FinancialColors>? other, double t) {
    if (other is! FinancialColors) return this;

    return FinancialColors(
      credit: Color.lerp(credit, other.credit, t)!,
      onCredit: Color.lerp(onCredit, other.onCredit, t)!,
      creditContainer: Color.lerp(creditContainer, other.creditContainer, t)!,
      debit: Color.lerp(debit, other.debit, t)!,
      onDebit: Color.lerp(onDebit, other.onDebit, t)!,
      debitContainer: Color.lerp(debitContainer, other.debitContainer, t)!,
    );
  }

  static FinancialColors of(BuildContext context) {
    return Theme.of(context).extension<FinancialColors>() ?? light;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is FinancialColors &&
        other.credit == credit &&
        other.onCredit == onCredit &&
        other.creditContainer == creditContainer &&
        other.debit == debit &&
        other.onDebit == onDebit &&
        other.debitContainer == debitContainer;
  }

  @override
  int get hashCode => Object.hash(
        credit,
        onCredit,
        creditContainer,
        debit,
        onDebit,
        debitContainer,
      );
}
