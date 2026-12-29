/// Rutas de la app y redirecciones según la sesión.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:go_router/go_router.dart';

const _publicRoutes = {'/login', '/forgot-password'};
const _entryRoutes = {
  '/',
  '/login',
  '/forgot-password',
  '/set-password',
  '/onboarding',
};

/// Adónde redirigir (o null para quedarse) según la sesión y la primera vez.
String? authRedirect({
  required AuthStatus status,
  required bool onboarded,
  required String location,
}) {
  switch (status) {
    case AuthStatus.signedOut:
      return _publicRoutes.contains(location) ? null : '/login';
    case AuthStatus.needsPassword:
      return location == '/set-password' ? null : '/set-password';
    case AuthStatus.signedIn:
      if (!onboarded) return location == '/onboarding' ? null : '/onboarding';
      return _entryRoutes.contains(location) ? '/practice' : null;
  }
}

/// Pantallas de cada ruta. Se rellenan a medida que existen; por defecto, un
/// marcador con el nombre de la ruta.
class AppScreens {
  const new({
    this.login,
    this.forgotPassword,
    this.setPassword,
    this.onboarding,
    this.progress,
    this.practice,
    this.structures,
    this.ranking,
    this.passport,
    this.profile,
    this.session,
    this.journal,
  });

  final WidgetBuilder? login;
  final WidgetBuilder? forgotPassword;
  final WidgetBuilder? setPassword;
  final WidgetBuilder? onboarding;
  final WidgetBuilder? progress;
  final WidgetBuilder? practice;
  final WidgetBuilder? structures;
  final WidgetBuilder? ranking;
  final WidgetBuilder? passport;
  final WidgetBuilder? profile;
  final Widget Function(BuildContext, Object? extra)? session;
  final Widget Function(BuildContext, Object? extra)? journal;
}

GoRouter buildRouter({
  required Stream<AuthStatus> authChanges,
  required AuthStatus Function() currentAuth,
  required Future<bool> Function() isOnboarded,
  AppScreens screens = const AppScreens(),
}) {
  Widget page(WidgetBuilder? b, BuildContext c, String name) =>
      b?.call(c) ?? Scaffold(body: Center(child: Text(name)));

  return GoRouter(
    initialLocation: '/practice',
    refreshListenable: _StreamListenable(authChanges),
    redirect: (context, state) async {
      final status = currentAuth();
      final onboarded = status == AuthStatus.signedIn && await isOnboarded();
      return authRedirect(
        status: status,
        onboarded: onboarded,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (c, _) => page(screens.login, c, 'login'),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (c, _) => page(screens.forgotPassword, c, 'forgot-password'),
      ),
      GoRoute(
        path: '/set-password',
        builder: (c, _) => page(screens.setPassword, c, 'set-password'),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (c, _) => page(screens.onboarding, c, 'onboarding'),
      ),
      // El pasaporte de logros se abre desde Perfil.
      GoRoute(
        path: '/passport',
        builder: (c, _) => page(screens.passport, c, 'passport'),
      ),
      GoRoute(
        path: '/session',
        builder: (c, s) =>
            screens.session?.call(c, s.extra) ??
            const Scaffold(body: Center(child: Text('session'))),
      ),
      GoRoute(
        path: '/journal',
        builder: (c, s) =>
            screens.journal?.call(c, s.extra) ??
            const Scaffold(body: Center(child: Text('journal'))),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (c, _) => page(screens.practice, c, 'practice'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/structures',
                builder: (c, _) => page(screens.structures, c, 'structures'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (c, _) => page(screens.progress, c, 'progress'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ranking',
                builder: (c, _) => page(screens.ranking, c, 'ranking'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (c, _) => page(screens.profile, c, 'profile'),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Contenedor con la barra inferior: Tarjetas · Estructuras · Progreso ·
/// Ranking · Perfil.
class HomeShell extends StatelessWidget {
  const new({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            label: 'Tarjetas',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            label: 'Estructuras',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            label: 'Progreso',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            label: 'Ranking',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _StreamListenable extends ChangeNotifier {
  new(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    unawaited(_sub.cancel());
    super.dispose();
  }
}
