import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/owner_home.dart';
import 'screens/owner_login.dart';
import 'screens/renter_shell.dart';
import 'screens/welcome.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.init();
  runApp(DachaBorApp(state: state));
}

class DachaBorApp extends StatelessWidget {
  const DachaBorApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'DachaBor',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const RootGate(),
      ),
    );
  }
}

/// Birinchi ochilishda rol tanlanadi, keyin to'g'ridan-to'g'ri kerakli bo'limga kiriladi.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.role == null) return const WelcomeScreen();
    if (s.role == 'owner') return s.isOwner ? const OwnerHomeScreen() : const OwnerLoginScreen();
    return const RenterShell();
  }
}
