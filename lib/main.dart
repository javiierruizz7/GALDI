import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/app.dart';
import 'package:galdi/core/config.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/router.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:galdi/features/auth/presentation/forgot_password_screen.dart';
import 'package:galdi/features/auth/presentation/login_screen.dart';
import 'package:galdi/features/auth/presentation/set_password_screen.dart';
import 'package:galdi/features/map/presentation/map_screen.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.isComplete) {
    runApp(const _ConfigError());
    return;
  }
  // Antes de inicializar Supabase, que limpia la URL del enlace.
  final openedFromLink = SupabaseAuthRepository.isPasswordLink(Uri.base);
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  final client = Supabase.instance.client;
  final prefs = Prefs(await SharedPreferences.getInstance());
  final auth = SupabaseAuthRepository(
    client.auth,
    openedFromLink: openedFromLink,
    redirectUrl: '${Uri.base.origin}${Uri.base.path}',
  );
  final profiles = SupabaseProfileRepository(client);

  // La primera vez se comprueba en la BD; una vez completa, se recuerda
  // hasta cerrar sesión.
  var onboarded = false;
  auth.watch().listen((s) {
    if (s != AuthStatus.signedIn) onboarded = false;
  });
  Future<bool> isOnboarded() async {
    if (onboarded) return true;
    try {
      onboarded = (await profiles.load()).onboarded;
    } on Exception {
      onboarded = false;
    }
    return onboarded;
  }

  final router = buildRouter(
    authChanges: auth.watch(),
    currentAuth: () => auth.status,
    isOnboarded: isOnboarded,
    screens: AppScreens(
      login: (_) => const LoginScreen(),
      forgotPassword: (_) => const ForgotPasswordScreen(),
      setPassword: (_) => const SetPasswordScreen(),
      map: (_) => const MapScreen(),
    ),
  );
  runApp(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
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
