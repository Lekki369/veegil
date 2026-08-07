import 'package:flutter/widgets.dart';
import 'package:veegil/features/transactions/providers/payment_authorisation_provider.dart';

class FakePaymentAuthoriser implements PaymentAuthoriser {
  FakePaymentAuthoriser([this.result = PaymentAuthorisation.granted]);

  PaymentAuthorisation result;
  int calls = 0;
  String? lastAction;

  @override
  Future<PaymentAuthorisation> authorise(
    BuildContext context, {
    required String action,
  }) async {
    calls++;
    lastAction = action;
    return result;
  }
}
