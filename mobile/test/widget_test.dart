import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeos/features/auth/auth_provider.dart';
import 'package:lifeos/main.dart';

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier(super.ref);

  @override
  Future<void> restoreSession() async {
    state = const AuthState(loading: false);
  }
}

void main() {
  testWidgets('LifeOS renders onboarding when first launched', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'lifeos_onboarded': false});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => _FakeAuthNotifier(ref))],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LifeOS'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('LifeOS renders AuthScreen after onboarding when logged out', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'lifeos_onboarded': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => _FakeAuthNotifier(ref))],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
