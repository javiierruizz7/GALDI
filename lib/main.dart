import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/app.dart';
import 'package:galdi/core/config.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/router.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.isComplete) {
    runApp(const _ConfigError());
    return;
  }
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  final prefs = Prefs(await SharedPreferences.getInstance());
  final auth = Supabase.instance.client.auth;
  // Provisional: la Task 10 usa AuthRepository y ProfileRepository.
  AuthStatus current() =>
      auth.currentSession == null ? AuthStatus.signedOut : AuthStatus.signedIn;
  final router = buildRouter(
    authChanges: auth.onAuthStateChange.map((_) => current()),
    currentAuth: current,
    isOnboarded: () async => true,
  );
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: GaldiApp(router: router),
    ),
  );
}

class _ConfigError extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Falta la configuración: compila con '
            '--dart-define-from-file=config/local.json',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
