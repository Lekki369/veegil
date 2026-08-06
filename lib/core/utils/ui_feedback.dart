import 'package:flutter/material.dart';
import '../theme/financial_colors.dart';

class UIFeedback {
  static void showSuccess(BuildContext context, String message) {
    final financial = FinancialColors.of(context);

    _show(
      context,
      message: message,
      icon: Icons.check_circle,
      background: financial.credit,
      foreground: financial.onCredit,
    );
  }

  static void showError(BuildContext context, String message) {
    final colorScheme = Theme.of(context).colorScheme;

    _show(
      context,
      message: message,
      icon: Icons.error_outline,
      background: colorScheme.error,
      foreground: colorScheme.onError,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color background,
    required Color foreground,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: TextStyle(color: foreground)),
              ),
            ],
          ),
          backgroundColor: background,
        ),
      );
  }
}
