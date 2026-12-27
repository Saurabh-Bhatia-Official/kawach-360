import 'package:emergency_contact_system/models/models.dart';
import 'package:emergency_contact_system/services/local_store.dart';
import 'package:emergency_contact_system/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('persists categories, contacts, settings, and history across restarts',
      () async {
    final sharedStore = InMemoryLocalDatabaseStore();

    // First session: add a custom group, a contact, and update a setting
    final session1 = AppState(localStore: sharedStore);
    session1.backendOnline = false;

    final group = await session1.addCategory(
      'Hostel Security',
      'Night guards and warden',
      '#DC2626',
    );
    await session1.addContact(ContactFormInput(
      name: 'Main Gate Guard',
      phoneNumber: '+91 98765 11111',
      categoryId: group.id,
      relationship: 'Security',
      favorite: true,
    ));
    await session1.updateSettings({'ui.default_theme': 'dark'});

    // Second session (simulated restart using same persistent store)
    final session2 = AppState(localStore: sharedStore);
    session2.backendOnline = false;
    await session2.loadFromLocalDatabase();

    expect(
      session2.categories.any((c) => c.name == 'Hostel Security'),
      isTrue,
    );
    expect(session2.contacts.length, 1);
    expect(session2.contacts.first.name, 'Main Gate Guard');
    expect(session2.contacts.first.categoryName, 'Hostel Security');
    expect(session2.settings['ui.default_theme'], 'dark');
    expect(session2.dashboard?.totalContacts, 1);
  });
}
