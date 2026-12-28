import 'package:emergency_contact_system/main.dart';
import 'package:emergency_contact_system/models/models.dart';
import 'package:emergency_contact_system/screens/splash_screen.dart';
import 'package:emergency_contact_system/services/local_store.dart';
import 'package:emergency_contact_system/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders dashboard and supports navigation tabs', (tester) async {
    final state = AppState(localStore: InMemoryLocalDatabaseStore());
    state.backendOnline = false;

    await tester.pumpWidget(EcmsApp(appState: state));
    await tester.pumpAndSettle();

    expect(find.text('Kawach 360'), findsWidgets);
    expect(find.text('Total Saved Contacts'), findsOneWidget);
    // Offline banner popup must not appear
    expect(find.textContaining('Backend API unreachable'), findsNothing);

    // Navigate to Contacts
    await tester.tap(find.text('Contacts').first);
    await tester.pumpAndSettle();
    expect(find.text('No emergency contacts saved yet'), findsOneWidget);

    // Add a contact through AppState and verify card + SMS button appear (no Call button)
    await state.addContact(const ContactFormInput(
      name: 'Trusted Neighbor',
      phoneNumber: '+1 555 234 5678',
      categoryId: 6,
      relationship: 'Neighbor',
    ));
    await tester.pumpAndSettle();
    expect(find.text('Trusted Neighbor'), findsOneWidget);
    expect(find.text('SMS'), findsOneWidget);
    expect(find.text('Call'), findsNothing);

    // Navigate to top-level Group Alert tab (starts at clean group picker)
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byIcon(Icons.sms_outlined),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Neighbors'), findsOneWidget);
    await tester.tap(find.text('Neighbors'));
    await tester.pumpAndSettle();
    expect(find.text('Neighbors'), findsOneWidget);
    expect(find.text('Send Group SMS (1)'), findsOneWidget);
    expect(find.text('Police & Security'), findsNothing);

    // Navigate to Alert History
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    expect(find.text('No alert history yet'), findsOneWidget);

    // Navigate to Settings
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Localhost Backend & Database'), findsOneWidget);
  });

  testWidgets('shows passcode gate when optional login is enabled', (tester) async {
    final state = AppState(localStore: InMemoryLocalDatabaseStore());
    state.settings['security.login_enabled'] = 'true';
    state.isUnlocked = false;

    await tester.pumpWidget(EcmsApp(appState: state));
    await tester.pumpAndSettle();

    expect(find.text('Unlock'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('Total Saved Contacts'), findsOneWidget);
  });

  testWidgets('renders splash screen with Kawach 360 logo asset', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
