import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:secure_application/secure_application.dart';

class SecureInitializer extends HookWidget {
  const SecureInitializer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SecureApplicationProvider.of(context)?.secure();
      });
      return null;
    }, const []);

    return child;
  }
}
