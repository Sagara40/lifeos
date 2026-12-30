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
        child: const LifeOsApp(skipSplash: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LifeOS'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('LifeOS enters Demo Space and navigates across all primary tabs', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'lifeos_onboarded': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith((ref) => _FakeAuthNotifier(ref))],
        child: const LifeOsApp(skipSplash: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.text('Explore Demo Space (Sample Data)'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Hello, Aarav'), findsOneWidget);

    await tester.tap(find.text('My Life'));
    await tester.pumpAndSettle();
    expect(find.text('Life Balance'), findsOneWidget);

    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();
    expect(find.text('Senior Engineer Onboarding at NovaTech'), findsOneWidget);

    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();
    expect(find.text('LifeOS AI Assistant'), findsOneWidget);

    await tester.tap(find.text('Vault'));
    await tester.pumpAndSettle();
    expect(find.text('Indian Passport (Aarav)'), findsOneWidget);
  });
}
