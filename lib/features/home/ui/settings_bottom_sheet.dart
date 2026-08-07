import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../core/security/biometric_availability.dart';
import '../../../core/utils/ui_feedback.dart';
import '../../auth/providers/auth_providers.dart';
import '../../auth/providers/biometric_providers.dart';
import '../../auth/providers/remembered_phone_provider.dart';
import '../../transactions/ui/password_confirmation_sheet.dart';

class SettingsBottomSheet extends ConsumerWidget {
  const SettingsBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SettingsBottomSheet(),
    );
  }

  Future<void> _enrol(
    BuildContext context,
    WidgetRef ref,
    String phoneNumber,
  ) async {
    final password = await PasswordConfirmationSheet.verify(
      context,
      action: 'turn on biometric approval',
    );
    if (password == null || !context.mounted) return;

    final result = await ref.read(biometricEnrolmentProvider).enrol(
          phoneNumber: phoneNumber,
          password: password,
        );
    if (!context.mounted || result.isSilent) return;

    result.isSuccess
        ? UIFeedback.showSuccess(context, 'Biometric approval is on.')
        : UIFeedback.showError(
            context,
            'Could not turn on biometric approval. Please try again.',
          );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final availability = ref.watch(biometricAvailabilityProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final rememberedPhone = ref.watch(rememberedPhoneProvider);
    final phoneNumber = ref.watch(authNotifierProvider).value?.phoneNumber;

    final resolved = availability.asData?.value;
    final canUseBiometrics = resolved?.isAvailable ?? false;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                header: true,
                child: Text(
                  'Settings',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: canUseBiometrics && biometricEnabled,
              onChanged: canUseBiometrics && phoneNumber != null
                  ? (wanted) {
                      HapticFeedback.lightImpact();
                      wanted
                          ? _enrol(context, ref, phoneNumber)
                          : ref.read(biometricEnrolmentProvider).forget();
                    }
                  : null,
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Approve payments with biometrics'),
              subtitle: Text(
                availability.isLoading
                    ? 'Checking this device…'
                    : (resolved ?? BiometricAvailability.unavailable).explanation,
              ),
            ),
            SwitchListTile(
              value: rememberedPhone != null,
              onChanged: (wanted) {
                HapticFeedback.lightImpact();
                final notifier = ref.read(rememberedPhoneProvider.notifier);

                if (wanted && phoneNumber != null) {
                  notifier.remember(phoneNumber);
                } else {
                  notifier.forget();
                }
              },
              secondary: const Icon(Icons.phone_iphone),
              title: const Text('Remember my phone number'),
              subtitle: const Text(
                'Fills it in next time you log in. Your password is never saved.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
