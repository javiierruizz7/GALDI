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
import 'package:galdi/features/game/presentation/passport_screen.dart';
import 'package:galdi/features/game/presentation/ranking_screen.dart';
import 'package:galdi/features/onboarding/presentation/onboarding_flow.dart';
import 'package:galdi/features/practice/presentation/practice_screen.dart';
import 'package:galdi/features/profile/data/onboarding_check.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/presentation/profile_screen.dart';
import 'package:galdi/features/progress/presentation/progress_screen.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:galdi/features/session/presentation/journal_screen.dart';
import 'package:galdi/features/session/presentation/session_screen.dart';
import 'package:galdi/features/structures/presentation/structures_screen.dart';
import 'package:go_router/go_router.dart';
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

  final isOnboarded = OnboardingCheck(profiles.load);
  auth.watch().listen((s) {
    if (s != AuthStatus.signedIn) isOnboarded.reset();
  });

  final router = buildRouter(
    authChanges: auth.watch(),
    currentAuth: () => auth.status,
    isOnboarded: isOnboarded.call,
    screens: AppScreens(
      login: (_) => const LoginScreen(),
      forgotPassword: (_) => const ForgotPasswordScreen(),
      setPassword: (_) => const SetPasswordScreen(),
      onboarding: (_) => const OnboardingFlow(),
      progress: (_) => const ProgressScreen(),
      practice: (_) => const PracticeScreen(),
      structures: (_) => const StructuresScreen(),
      ranking: (_) => const RankingScreen(),
      passport: (_) => const PassportScreen(),
      profile: (_) => const ProfileScreen(),
      // Sin petición (p. ej. al recargar en /session) se vuelve al inicio.
      session: (_, extra) => extra is SessionRequest
          ? SessionScreen(request: extra)
          : const _BackHome(),
      journal: (_, extra) => extra is FinishedSession
          ? JournalScreen(done: extra)
          : const _BackHome(),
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

class _BackHome extends StatefulWidget {
  const new();

  @override
  State<_BackHome> createState() => _BackHomeState();
}

class _BackHomeState extends State<_BackHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) GoRouter.of(context).go('/practice');
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}
