import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/biometric_result.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../auth/providers/biometric_providers.dart';
import '../ui/password_confirmation_sheet.dart';

enum PaymentAuthorisation { granted, declined, abandoned }

final paymentAuthorisationProvider = Provider<PaymentAuthoriser>(
  (ref) => PaymentAuthoriser(ref),
);

class PaymentAuthoriser {
  PaymentAuthoriser(this._ref);

  final Ref _ref;

  Future<PaymentAuthorisation> authorise(
    BuildContext context, {
    required String action,
  }) async {
    if (_ref.read(biometricEnabledProvider)) {
      final result = await _promptForBiometric(action);

      if (result.isSuccess) return PaymentAuthorisation.granted;

      if (result.isSilent) return PaymentAuthorisation.abandoned;

      if (result.isRejection) {
        final disabled = await _ref.read(biometricLockoutProvider).recordFailure();
        if (disabled && context.mounted) {
          UIFeedback.showError(context, BiometricLockout.message);
        }
      }
    }

    if (!context.mounted) return PaymentAuthorisation.abandoned;

    final confirmed = await PasswordConfirmationSheet.show(
      context,
      action: action,
    );

    if (!confirmed) return PaymentAuthorisation.declined;

    return PaymentAuthorisation.granted;
  }

  Future<BiometricResult> _promptForBiometric(String action) {
    return _ref.read(sessionTimeoutServiceProvider).suppressWhile(
          () => _ref.read(biometricServiceProvider).authenticate(
                reason: 'Confirm your identity to $action',
              ),
        );
  }
}
