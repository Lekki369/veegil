import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../providers/transaction_action_provider.dart';
import '../providers/transactions_pagination_provider.dart';
import '../../auth/providers/auth_providers.dart';
import '../../../core/utils/ui_feedback.dart';

class DepositBottomSheet extends HookConsumerWidget {
  const DepositBottomSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Initialize the controller
    final amountController = useTextEditingController();
    
    // 2. Create a reactive state to track validation
    final isFormValid = useState(false);

    // 3. Re-evaluate validation whenever the text changes
    useEffect(() {
      void validateForm() {
        final amount = double.tryParse(amountController.text) ?? 0;
        final isValid = amount > 0 && amount <= 10000000;
        if (isFormValid.value != isValid) {
          isFormValid.value = isValid;
        }
      }

      amountController.addListener(validateForm);
      return () => amountController.removeListener(validateForm);
    }, [amountController]);

    // 4. Listen for success/error to show toasts and pop the sheet
    ref.listen(transactionActionProvider, (previous, next) {
      if (next.hasError) {
        UIFeedback.showError(context, next.error.toString());
      } else if (next.hasValue && previous?.isLoading == true) {
        UIFeedback.showSuccess(context, 'Deposit completed successfully.');
        // Trigger a refresh of the transaction list and balance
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
          const Text('Deposit Funds', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),

          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₦ ', 
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              // 5. Button is disabled if form is invalid OR if it's currently loading
              onPressed: (!isFormValid.value || actionState.isLoading)
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      final amount = double.parse(amountController.text);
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
