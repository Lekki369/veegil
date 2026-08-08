import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../providers/auth_providers.dart';
import '../providers/biometric_providers.dart';
import '../providers/remembered_phone_provider.dart';
import '../providers/session_end_reason_provider.dart';
import '../../../core/utils/ui_feedback.dart';
import 'session_ended_sheet.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phoneController = useTextEditingController();
    final passwordController = useTextEditingController();
    final isSignUp = useState(false);

    final authState = ref.watch(authNotifierProvider);

    final sessionEndReason = ref.watch(sessionEndReasonProvider);

    final biometricAccount = ref.watch(biometricAccountProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final rememberedPhone = ref.watch(rememberedPhoneProvider);

    final canUnlock = !isSignUp.value &&
        biometricEnabled &&
        biometricAccount != null &&
        (ref.watch(biometricAvailabilityProvider).asData?.value.isAvailable ??
            false);

    useEffect(() {
      final prefill = rememberedPhone ?? biometricAccount;
      if (prefill != null && phoneController.text.isEmpty) {
        phoneController.text = prefill;
      }
      return null;
    }, [rememberedPhone, biometricAccount]);

    useEffect(() {
      if (sessionEndReason == null) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;
        ref.read(sessionEndReasonProvider.notifier).clear();
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          builder: (_) => SessionEndedSheet(reason: sessionEndReason),
        );
      });

      return null;
    }, [sessionEndReason]);

    ref.listen(authNotifierProvider, (previous, next) {
      if (next.hasError) {
        UIFeedback.showError(context, next.error.toString());
      }
    });

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),
                  Semantics(
                    header: true,
                    child: Text(
                      isSignUp.value ? 'Create Account' : 'Welcome Back',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSignUp.value
                        ? 'Sign up to get started'
                        : 'Log in to your Veegil account',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                      helperText: 'Your phone number is your account number',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock),
                      helperText: '8 to 128 characters',
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: authState.isLoading
                          ? null
                          : () {
                              final phone = phoneController.text.trim();
                              final password = passwordController.text;
                              if (phone.isEmpty || password.isEmpty) {
                                UIFeedback.showError(context, 'Please fill in all fields.');
                                return;
                              }

                              final phoneRegex = RegExp(r'^\d{10,15}$');
                              if (!phoneRegex.hasMatch(phone)) {
                                UIFeedback.showError(context, 'Please enter a valid phone number (10-15 digits).');
                                return;
                              }
                              if (password.length < 8 || password.length > 128) {
                                UIFeedback.showError(context, 'Password must be 8-128 characters.');
                                return;
                              }
                              if (isSignUp.value) {
                                ref.read(authNotifierProvider.notifier).signup(phone, password);
                              } else {
                                ref.read(authNotifierProvider.notifier).login(phone, password);
                              }
                            },
                      child: authState.isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(isSignUp.value ? 'Sign Up' : 'Log In'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (canUnlock)
                    OutlinedButton.icon(
                      onPressed: authState.isLoading
                          ? null
                          : () async {
                              final unlock = await ref
                                  .read(authNotifierProvider.notifier)
                                  .loginWithBiometrics();

                              if (!unlock.biometricsDisabled) return;
                              if (!context.mounted) return;

                              UIFeedback.showError(
                                context,
                                BiometricLockout.message,
                              );
                            },
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Log in with biometrics'),
                    ),
                  TextButton(
                    onPressed: () => isSignUp.value = !isSignUp.value,
                    child: Text(
                      isSignUp.value
                          ? 'Already have an account? Log In'
                          : "Don't have an account? Sign Up",
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
