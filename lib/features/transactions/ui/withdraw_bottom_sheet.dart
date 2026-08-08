import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/amount_validation.dart';
import '../providers/payment_authorisation_provider.dart';
import '../providers/transaction_action_provider.dart';
import '../providers/transactions_pagination_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../auth/providers/biometric_providers.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/ui_feedback.dart';
import 'available_balance_label.dart';

class WithdrawBottomSheet extends HookConsumerWidget {
  const WithdrawBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amountController = useTextEditingController();

    final availableBalance = ref.watch(authNotifierProvider).value?.balance;

    final problem = useState<AmountProblem?>(AmountProblem.missing);

    useEffect(() {
      void validateForm() {
        problem.value = AmountValidation.problemWith(
          AmountValidation.parse(amountController.text),
          available: availableBalance,
        );
      }

      validateForm();
      amountController.addListener(validateForm);
      return () => amountController.removeListener(validateForm);
    }, [amountController, availableBalance]);

    final actionTriggered = useState(false);

    ref.listen(transactionActionProvider, (previous, next) {
      if (!actionTriggered.value) return;
      if (next.hasError) {
        actionTriggered.value = false;
        UIFeedback.showError(context, next.error.toString());
      } else if (next.hasValue && previous?.isLoading == true) {
        actionTriggered.value = false;
        UIFeedback.showSuccess(context, 'Withdrawal completed successfully.');

        ref.read(biometricLockoutProvider).recordSuccess();
        ref.invalidate(transactionsPaginationProvider);
        ref.invalidate(authNotifierProvider);
        Navigator.of(context).pop();
      }
    });

    final actionState = ref.watch(transactionActionProvider);
    final authorising = useState(false);

    Future<void> confirmWithdrawal() async {
      HapticFeedback.lightImpact();

      final amount = AmountValidation.parse(amountController.text);
      if (amount == null) return;

      authorising.value = true;
      final authorisation = await ref.read(paymentAuthorisationProvider).authorise(
            context,
            action: 'withdraw ${amount.formatted()}',
          );
      if (!context.mounted) return;
      authorising.value = false;

      if (authorisation != PaymentAuthorisation.granted) return;

      actionTriggered.value = true;
      await ref.read(transactionActionProvider.notifier).executeWithdraw(
            amount: amount.asDouble,
          );
    }

    final busy = actionState.isLoading || authorising.value;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20, right: 20, top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Withdraw Funds',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 20),

          if (availableBalance != null) ...[
            AvailableBalanceLabel(balance: availableBalance),
            const SizedBox(height: 20),
          ],

          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [CurrencyInputFormatter()],
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '₦ ',
              helperText: 'Amount in naira',
              errorText: AmountValidation.messageFor(
                problem.value,
                available: availableBalance,
              ),
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (problem.value != null || busy) ? null : confirmWithdrawal,
              child: actionState.isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Confirm Withdrawal'),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
