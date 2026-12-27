import 'package:emergency_contact_system/models/models.dart';
import 'package:emergency_contact_system/screens/group_call_screen.dart';
import 'package:emergency_contact_system/services/local_store.dart';
import 'package:emergency_contact_system/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'shows only active group name while calling, supports Call Group at Once and Change Group',
      (tester) async {
    final state = AppState(localStore: InMemoryLocalDatabaseStore());
    state.backendOnline = false;

    await state.addContact(const ContactFormInput(
      name: 'Alice Family',
      phoneNumber: '+1 555 111 0001',
      categoryId: 1,
      relationship: 'Sister',
      favorite: true,
    ));
    await state.addContact(const ContactFormInput(
      name: 'Bob Family',
      phoneNumber: '+1 555 111 0002',
      categoryId: 1,
      relationship: 'Brother',
      favorite: false,
    ));
    await state.addContact(const ContactFormInput(
      name: 'Dr. Clinic',
      phoneNumber: '+1 555 222 0001',
      categoryId: 2,
      relationship: 'Doctor',
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: GroupCallScreen(initialCategoryId: 1, embedded: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Only active group name is shown while calling (all other categories hidden!)
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Medical'), findsNothing);
    expect(find.text('Police & Security'), findsNothing);
    expect(find.text('Call Family at Once'), findsOneWidget);
    expect(find.text('Send Group SMS'), findsOneWidget);
    expect(find.text('Call Alice Family'), findsOneWidget);
    expect(state.callHistory, isEmpty);

    // Record Alice -> advances to Bob
    await tester.ensureVisible(find.text('Connected / Done'));
    await tester.tap(find.text('Connected / Done'));
    await tester.pumpAndSettle();
    expect(find.text('Call Bob Family'), findsOneWidget);
    expect(find.text('1 / 2 handled  •  1 connected'), findsOneWidget);

    // Skip Bob -> completion summary
    await tester.ensureVisible(find.text('Skip to Next'));
    await tester.tap(find.text('Skip to Next'));
    await tester.pumpAndSettle();
    expect(find.text('Group Session Complete'), findsOneWidget);

    // Return to group picker via Change Group button
    await tester.ensureVisible(find.byTooltip('Change Group'));
    await tester.tap(find.byTooltip('Change Group'));
    await tester.pumpAndSettle();
    expect(find.text('Medical'), findsOneWidget);

    // Switch into Medical -> only Medical shown
    await tester.tap(find.text('Medical'));
    await tester.pumpAndSettle();
    expect(find.text('Medical'), findsOneWidget);
    expect(find.text('Family'), findsNothing);
    expect(find.text('Call Dr. Clinic'), findsOneWidget);

    // Edit group name + add conference bridge link -> Call Group at Once enabled
    await tester.tap(find.text('Edit Group'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Health & Doctors');
    await tester.enterText(
      find.byType(TextField).at(2),
      'https://meet.jit.si/kawach-doctors',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Health & Doctors'), findsOneWidget);
    expect(find.text('Call Health & Doctors at Once'), findsOneWidget);
    expect(find.text('Call Group at Once'), findsOneWidget);
    expect(state.contacts.firstWhere((c) => c.name == 'Dr. Clinic').categoryName,
        'Health & Doctors');
  });
}
