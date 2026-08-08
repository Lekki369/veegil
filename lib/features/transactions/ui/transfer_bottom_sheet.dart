import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/amount_validation.dart';
import '../providers/payment_authorisation_provider.dart';
import '../providers/transaction_action_provider.dart';
import '../providers/transactions_pagination_provider.dart';
import '../../accounts/providers/directory_search_provider.dart';
import '../../accounts/ui/directory_skeleton_loader.dart';
import '../../auth/providers/auth_providers.dart';
import '../../auth/providers/biometric_providers.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/ui_feedback.dart';
import 'available_balance_label.dart';

class TransferBottomSheet extends HookConsumerWidget {
  const TransferBottomSheet({super.key});

  static final RegExp _phonePattern = RegExp(r'^\d{10,15}$');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phoneController = useTextEditingController();
    final amountController = useTextEditingController();

    final availableBalance = ref.watch(authNotifierProvider).value?.balance;

    final amountProblem = useState<AmountProblem?>(AmountProblem.missing);
    final isPhoneValid = useState(false);

    useEffect(() {
      void validateForm() {
        amountProblem.value = AmountValidation.problemWith(
          AmountValidation.parse(amountController.text),
          available: availableBalance,
        );
        isPhoneValid.value = _phonePattern.hasMatch(phoneController.text.trim());
      }

      validateForm();
      phoneController.addListener(validateForm);
      amountController.addListener(validateForm);

      return () {
        phoneController.removeListener(validateForm);
        amountController.removeListener(validateForm);
      };
    }, [phoneController, amountController, availableBalance]);

    final actionTriggered = useState(false);

    ref.listen(transactionActionProvider, (previous, next) {
      if (!actionTriggered.value) return;
      if (next.hasError) {
        actionTriggered.value = false;
        UIFeedback.showError(context, next.error.toString());
      } else if (next.hasValue && previous?.isLoading == true) {
        actionTriggered.value = false;
        UIFeedback.showSuccess(context, 'Transfer completed successfully.');

        ref.read(biometricLockoutProvider).recordSuccess();
        ref.invalidate(transactionsPaginationProvider);
        ref.invalidate(authNotifierProvider);
        Navigator.of(context).pop();
      }
    });

    final isContactSelected = useState(false);

    final searchResults = ref.watch(directorySearchProvider);
    final actionState = ref.watch(transactionActionProvider);

    final isFormValid = amountProblem.value == null && isPhoneValid.value;
    final authorising = useState(false);

    Future<void> confirmTransfer() async {
      HapticFeedback.lightImpact();

      final amount = AmountValidation.parse(amountController.text);
      if (amount == null) return;

      final recipient = phoneController.text.trim();

      authorising.value = true;
      final authorisation = await ref.read(paymentAuthorisationProvider).authorise(
            context,
            action: 'send ${amount.formatted()} to $recipient',
          );
      if (!context.mounted) return;
      authorising.value = false;

      if (authorisation != PaymentAuthorisation.granted) return;

      actionTriggered.value = true;
      await ref.read(transactionActionProvider.notifier).executeTransfer(
            phoneNumber: recipient,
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
              'Transfer Funds',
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
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Recipient Phone Number'),
            onChanged: (value) {
              isContactSelected.value = false;
              ref.read(directorySearchQueryProvider.notifier).updateQuery(value);
            },
          ),

          if (phoneController.text.isNotEmpty && !isContactSelected.value)
            SizedBox(
              height: 120,
              child: searchResults.when(
                data: (users) {
                  if (users.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        'No matching contacts found.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person, size: 16)),
                        title: Text(users[index].phoneNumber),
                        onTap: () {
                          phoneController.text = users[index].phoneNumber;
                          isContactSelected.value = true;
                          ref.read(directorySearchQueryProvider.notifier).updateQuery('');
                        },
                      );
                    },
                  );
                },
                loading: () => const DirectorySkeletonLoader(),
                error: (e, _) => Text(
                  'Error loading contacts',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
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
              errorText: AmountValidation.messageFor(
                amountProblem.value,
                available: availableBalance,
              ),
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (!isFormValid || busy) ? null : confirmTransfer,
              child: actionState.isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Send Money'),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
