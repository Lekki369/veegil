import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'core/routing/app_router.dart';
import 'core/storage/local_transaction_cache.dart';
import 'features/transactions/providers/transaction_repository_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Hive with the app's document directory
  final appDir = await getApplicationDocumentsDirectory();
  Hive.init(appDir.path);

  // Initialise the transaction cache (opens the Hive box once)
  final transactionCache = LocalTransactionCache();
  await transactionCache.init();

  runApp(
    ProviderScope(
      overrides: [
        // Provide the pre-initialised cache instance
        localTransactionCacheProvider.overrideWithValue(transactionCache),
      ],
      child: const VeegilApp(),
    ),
  );
}

class VeegilApp extends ConsumerWidget {
  const VeegilApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Veegil',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
