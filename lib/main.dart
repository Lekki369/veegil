import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:secure_application/secure_application.dart';
import 'core/routing/app_router.dart';
import 'core/storage/local_transaction_cache.dart';
import 'features/transactions/providers/transaction_repository_provider.dart';
import 'features/home/providers/balance_obfuscation_provider.dart';
import 'core/security/device_integrity_service.dart';

/// Global navigator key used by the device integrity service to show
/// security dialogs from anywhere in the app.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Hive with the app's document directory
  final appDir = await getApplicationDocumentsDirectory();
  Hive.init(appDir.path);

  // Initialise the transaction cache (opens the Hive box once)
  final transactionCache = LocalTransactionCache();
  await transactionCache.init();
  
  // Initialise SharedPreferences
  final sharedPreferences = await SharedPreferences.getInstance();

  // Initialise device integrity checks (root/jailbreak, hooking, etc.)
  await DeviceIntegrityService.instance.initialise(
    navigatorKey: navigatorKey,
  );

  runApp(
    ProviderScope(
      overrides: [
        // Provide the pre-initialised cache instance
        localTransactionCacheProvider.overrideWithValue(transactionCache),
        // Provide SharedPreferences
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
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

    return SecureApplication(
      nativeRemoveDelay: 100,
      onNeedUnlock: (secureApplicationController) async {
        secureApplicationController?.authSuccess(unlock: true);
        return SecureApplicationAuthenticationStatus.SUCCESS;
      },
      child: SecureGate(
        blurr: 20,
        opacity: 0.5,
        lockedBuilder: (context, secureNotifier) => const Center(
          child: CircularProgressIndicator(),
        ),
        child: Builder(builder: (context) {
          // Immediately lock the application to enable screen protection
          SecureApplicationProvider.of(context)?.secure();
          return MaterialApp.router(
            title: 'Veegil',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
              useMaterial3: true,
            ),
            routerConfig: router,
          );
        }),
      ),
    );
  }
}
