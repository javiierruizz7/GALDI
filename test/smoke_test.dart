import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/app.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/core/router.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('arranca como GALDI con el tema océano', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Prefs(await SharedPreferences.getInstance());
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final router = buildRouter(
      authChanges: auth.stream,
      currentAuth: () => AuthStatus.signedOut,
      isOnboarded: () async => false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: GaldiApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.title, 'GALDI');
    expect(app.themeMode, ThemeMode.system);
  });
}
