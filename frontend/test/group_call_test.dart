import 'package:emergency_contact_system/models/models.dart';
import 'package:emergency_contact_system/screens/group_call_screen.dart';
import 'package:emergency_contact_system/services/local_store.dart';
import 'package:emergency_contact_system/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'Group Alert defaults to Want help!, supports custom message, and hides other categories',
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

    // Only active group name is shown while open (all other categories hidden!)
    expect(find.text('Family'), findsOneWidget);
    expect(find.text('Medical'), findsNothing);
    expect(find.text('Police & Security'), findsNothing);

    // Default emergency message is "Want help!" and phone call buttons are removed
    expect(state.defaultEmergencyMessage, 'Want help!');
    expect(find.text('Send Group SMS (1)'), findsOneWidget);
    expect(find.text('Call Family at Once'), findsNothing);
    expect(find.text('Call Alice Family'), findsNothing);

    // Customize message using a template or free typing
    await tester.enterText(
      find.byType(TextField).first,
      'Want help! At Main Gate.',
    );
    await tester.pumpAndSettle();
    expect(find.text('Want help! At Main Gate.'), findsOneWidget);

    // Return to group picker via Change Group button and switch to Medical
    await tester.ensureVisible(find.byTooltip('Change Group'));
    await tester.tap(find.byTooltip('Change Group'));
    await tester.pumpAndSettle();
    expect(find.text('Medical'), findsOneWidget);

    await tester.tap(find.text('Medical'));
    await tester.pumpAndSettle();
    expect(find.text('Medical'), findsOneWidget);
    expect(find.text('Family'), findsNothing);
    expect(find.text('Dr. Clinic'), findsOneWidget);
  });
}
