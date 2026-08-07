import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/amount_validation.dart';
import '../providers/transaction_action_provider.dart';
import '../providers/transactions_pagination_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/ui_feedback.dart';

class DepositBottomSheet extends HookConsumerWidget {
  const DepositBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amountController = useTextEditingController();

    final amountProblem = useState<AmountProblem?>(AmountProblem.missing);

    useEffect(() {
      void validateForm() {
        amountProblem.value = AmountValidation.problemWith(
          AmountValidation.parse(amountController.text),
        );
      }

      validateForm();
      amountController.addListener(validateForm);
      return () => amountController.removeListener(validateForm);
    }, [amountController]);

    final actionTriggered = useState(false);

    ref.listen(transactionActionProvider, (previous, next) {
      if (!actionTriggered.value) return;
      if (next.hasError) {
        actionTriggered.value = false;
        UIFeedback.showError(context, next.error.toString());
      } else if (next.hasValue && previous?.isLoading == true) {
        actionTriggered.value = false;
        UIFeedback.showSuccess(context, 'Deposit completed successfully.');

        ref.invalidate(transactionsPaginationProvider);
        ref.invalidate(authNotifierProvider);
        Navigator.of(context).pop();
      }
    });

    final actionState = ref.watch(transactionActionProvider);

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
              'Deposit Funds',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [CurrencyInputFormatter()],
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '₦ ',
              helperText: 'Amount in naira',
              errorText: AmountValidation.messageFor(amountProblem.value),
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(

              onPressed: (amountProblem.value != null || actionState.isLoading)
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      actionTriggered.value = true;
                      final rawAmount = amountController.text.replaceAll(',', '');
                      final amount = double.parse(rawAmount);
                      ref.read(transactionActionProvider.notifier).executeDeposit(
                        amount: amount,
                      );
                    },
              child: actionState.isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Confirm Deposit'),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
