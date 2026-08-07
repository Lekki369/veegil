import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../core/network/exceptions/api_exception.dart';
import '../../auth/providers/auth_providers.dart';

class PasswordConfirmationSheet extends HookConsumerWidget {
  const PasswordConfirmationSheet({super.key, required this.action});

  final String action;

  static Future<bool> show(BuildContext context, {required String action}) async {
    return await verify(context, action: action) != null;
  }

  static Future<String?> verify(
    BuildContext context, {
    required String action,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PasswordConfirmationSheet(action: action),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = useTextEditingController();
    final obscured = useState(true);
    final verifying = useState(false);
    final error = useState<String?>(null);

    Future<void> submit() async {
      if (verifying.value) return;

      final password = controller.text;
      if (password.isEmpty) {
        error.value = 'Enter your password.';
        return;
      }

      HapticFeedback.lightImpact();
      verifying.value = true;
      error.value = null;

      try {
        final matched =
            await ref.read(authNotifierProvider.notifier).verifyPassword(password);

        if (!context.mounted) return;

        if (matched) {
          Navigator.of(context).pop(password);
          return;
        }

        error.value = 'That password is incorrect.';
      } on ApiException catch (failure) {
        if (!context.mounted) return;
        error.value = failure.message;
      } finally {
        if (context.mounted) verifying.value = false;
      }
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Confirm it is you',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your password to $action.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                obscureText: obscured.value,
                autofocus: true,
                enabled: !verifying.value,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: error.value,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscured.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    tooltip: obscured.value ? 'Show password' : 'Hide password',
                    onPressed: () => obscured.value = !obscured.value,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: verifying.value ? null : submit,
                  child: verifying.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
