import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veegil/core/models/money.dart';
import 'package:veegil/features/transactions/models/transaction_model.dart';
import 'package:veegil/features/transactions/models/transaction_type.dart';
import 'package:veegil/features/transactions/ui/transaction_tile.dart';

void main() {
  TransactionModel transaction({
    TransactionType type = TransactionType.credit,
    double amount = 100.0,
    String? counterparty,
    String? note,
    DateTime? created,
  }) {
    return TransactionModel(
      id: 'tx_1',
      type: type,
      amount: Money.fromDouble(amount),
      phoneNumber: '08012345678',
      counterparty: counterparty,
      balance: Money.fromDouble(1000),
      note: note,
      created: created ?? DateTime.now(),
    );
  }

  Future<void> pumpTile(WidgetTester tester, TransactionModel tx) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TransactionTile(transaction: tx)),
      ),
    );
  }

  group('TransactionTile amount', () {
    testWidgets('prefixes a credit with a plus sign', (tester) async {
      await pumpTile(tester, transaction(amount: 250.00));

      expect(find.text('+₦250.00'), findsOneWidget);
    });

    testWidgets('prefixes a debit with a minus sign', (tester) async {
      await pumpTile(
        tester,
        transaction(type: TransactionType.debit, amount: 75.50),
      );

      expect(find.text('-₦75.50'), findsOneWidget);
    });

    testWidgets('shows a downward icon for a credit', (tester) async {
      await pumpTile(tester, transaction());

      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    });

    testWidgets('shows an upward icon for a debit', (tester) async {
      await pumpTile(tester, transaction(type: TransactionType.debit));

      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    });
  });

  group('TransactionTile label', () {
    testWidgets('falls back to a generic label when note is null', (tester) async {
      await pumpTile(tester, transaction(note: null));

      expect(find.text('Transaction'), findsOneWidget);
    });

    testWidgets('humanises a deposit note', (tester) async {
      await pumpTile(tester, transaction(note: 'deposit'));

      expect(find.text('Deposit'), findsOneWidget);
    });

    testWidgets('humanises a withdrawal note', (tester) async {
      await pumpTile(tester, transaction(note: 'withdrawal'));

      expect(find.text('Withdrawal'), findsOneWidget);
    });

    testWidgets('names the recipient on an outgoing transfer', (tester) async {
      await pumpTile(
        tester,
        transaction(note: 'transfer_out', counterparty: '08087654321'),
      );

      expect(find.text('Transfer to 08087654321'), findsOneWidget);
    });

    testWidgets('names the sender on an incoming transfer', (tester) async {
      await pumpTile(
        tester,
        transaction(note: 'transfer_in', counterparty: '08087654321'),
      );

      expect(find.text('Transfer from 08087654321'), findsOneWidget);
    });

    testWidgets('omits the counterparty when it is null', (tester) async {
      await pumpTile(tester, transaction(note: 'transfer_out'));

      expect(find.text('Transfer Out'), findsOneWidget);
    });

    testWidgets('shows an unrecognised note verbatim', (tester) async {
      await pumpTile(tester, transaction(note: 'reversal'));

      expect(find.text('reversal'), findsOneWidget);
    });
  });

  group('TransactionTile timestamp', () {
    testWidgets('shows "Just now" for a fresh transaction', (tester) async {
      await pumpTile(tester, transaction(created: DateTime.now()));

      expect(find.text('Just now'), findsOneWidget);
    });

    testWidgets('shows minutes for the last hour', (tester) async {
      await pumpTile(
        tester,
        transaction(
          created: DateTime.now().subtract(const Duration(minutes: 30)),
        ),
      );

      expect(find.text('30m ago'), findsOneWidget);
    });

    testWidgets('shows hours for the last day', (tester) async {
      await pumpTile(
        tester,
        transaction(created: DateTime.now().subtract(const Duration(hours: 5))),
      );

      expect(find.text('5h ago'), findsOneWidget);
    });

    testWidgets('shows days for the last week', (tester) async {
      await pumpTile(
        tester,
        transaction(created: DateTime.now().subtract(const Duration(days: 3))),
      );

      expect(find.text('3d ago'), findsOneWidget);
    });

    testWidgets('shows a calendar date beyond a week', (tester) async {
      await pumpTile(
        tester,
        transaction(created: DateTime(2026, 1, 15)),
      );

      expect(find.text('15/1/2026'), findsOneWidget);
    });
  });
}
