import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:secure_application/secure_application.dart';
import 'core/config/security_config.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/storage/local_transaction_cache.dart';
import 'core/storage/transaction_cache_cipher.dart';
import 'core/security/device_integrity_service.dart';
import 'core/security/secure_initializer.dart';
import 'features/transactions/providers/transaction_repository_provider.dart';
import 'features/home/providers/balance_obfuscation_provider.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appDir = await getApplicationDocumentsDirectory();
  Hive.init(appDir.path);

  final transactionCache = LocalTransactionCache();
  await transactionCache.init(
    cipher: await TransactionCacheCipher().resolve(),
  );

  final sharedPreferences = await SharedPreferences.getInstance();

  SecurityConfig.validate();

  if (SecurityConfig.isRaspEnabled) {
    await DeviceIntegrityService.instance.initialise(
      navigatorKey: navigatorKey,
    );
  }

  runApp(
    ProviderScope(
      overrides: [

        localTransactionCacheProvider.overrideWithValue(transactionCache),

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
      child: MaterialApp.router(
        title: 'Veegil',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: router,

        builder: (context, child) {
          return SecureInitializer(
            child: SecureGate(
              blurr: 20,
              opacity: 0.5,
              lockedBuilder: (context, secureNotifier) => const Center(
                child: CircularProgressIndicator(),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
