import 'package:flutter/material.dart';
import '../../../core/theme/financial_colors.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    final financial = FinancialColors.of(context);
    final isCredit = transaction.type == TransactionType.credit;
    final color = isCredit ? financial.credit : financial.debit;
    final container =
        isCredit ? financial.creditContainer : financial.debitContainer;
    final sign = isCredit ? '+' : '-';
    final icon = isCredit ? Icons.arrow_downward : Icons.arrow_upward;

    final label = _formatNote(transaction.note, transaction.counterparty);
    final amount = '$sign${transaction.amount.formatted()}';
    final when = _formatDate(transaction.created);

    return Semantics(
      label: '$label, ${isCredit ? 'received' : 'sent'} '
          '${transaction.amount.formatted()}, $when',
      excludeSemantics: true,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: container,
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          when,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        trailing: Text(
          amount,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }

  String _formatNote(String? note, String? counterparty) {
    if (note == null) return 'Transaction';
    switch (note) {
      case 'deposit':
        return 'Deposit';
      case 'withdrawal':
        return 'Withdrawal';
      case 'transfer_out':
        return counterparty != null ? 'Transfer to $counterparty' : 'Transfer Out';
      case 'transfer_in':
        return counterparty != null ? 'Transfer from $counterparty' : 'Transfer In';
      default:
        return note;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    return '${date.day}/${date.month}/${date.year}';
  }
}
