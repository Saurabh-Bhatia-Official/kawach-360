import 'package:emergency_contact_system/models/models.dart';
import 'package:emergency_contact_system/services/local_store.dart';
import 'package:emergency_contact_system/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('standalone initialize loads locally without contacting backend',
      () async {
    final store = InMemoryLocalDatabaseStore();
    final state = AppState(localStore: store);

    expect(state.backendSyncEnabled, isFalse);
    await state.initialize();
    expect(state.backendOnline, isFalse);
    expect(state.databaseMode, 'local-db');
    expect(state.startupMs, lessThan(2000));
  });

  test('detects duplicates by normalized phone or name and supports excludeId',
      () async {
    final state = AppState(localStore: InMemoryLocalDatabaseStore());
    final saved = await state.addContact(const ContactFormInput(
      name: 'City Hospital',
      phoneNumber: '+91 98765-43210',
      categoryId: 2,
      relationship: 'Emergency Hospital',
    ));

    expect(
      state.findDuplicates(name: 'Other Name', phoneNumber: '+919876543210'),
      hasLength(1),
    );
    expect(
      state.findDuplicates(name: 'city hospital', phoneNumber: '5550100'),
      hasLength(1),
    );
    expect(
      state.findDuplicates(
        name: 'City Hospital',
        phoneNumber: '+91 98765-43210',
        excludeId: saved.id,
      ),
      isEmpty,
    );
  });

  test('sorts alphabetically or recentlyAdded and searches 500 contacts < 100ms',
      () async {
    final state = AppState(localStore: InMemoryLocalDatabaseStore());
    final now = DateTime.now();
    state.contacts = List.generate(
      500,
      (i) => Contact(
        id: i + 1,
        name: i == 420 ? 'Zebra Rescue Desk' : 'Contact ${i.toString().padLeft(3, '0')}',
        phoneNumber: '+1 555 ${100 + (i ~/ 100)} ${1000 + i}',
        categoryId: (i % 8) + 1,
        categoryName: 'Family',
        relationship: 'Saved',
        favorite: i == 10,
        createdAt: now.add(Duration(seconds: i)),
        updatedAt: now.add(Duration(seconds: i)),
      ),
    );
    // Rebuild search index via clear-free refresh
    await state.refreshAll();

    final alpha = state.filterContacts(sortOrder: ContactSortOrder.alphabetical);
    expect(alpha.first.id, 11); // favorite pinned first

    final recent =
        state.filterContacts(sortOrder: ContactSortOrder.recentlyAdded);
    expect(recent.first.id, 500);

    final hits = state.filterContacts(query: 'zebra rescue');
    expect(hits, hasLength(1));
    expect(hits.first.id, 421);
    expect(state.lastSearchMs, lessThan(100));
  });

  test('clearAllLocalData wipes contacts, history, and custom groups',
      () async {
    final store = InMemoryLocalDatabaseStore();
    final state = AppState(localStore: store);

    final custom = await state.addCategory('Custom Group', '', '#0F766E');
    await state.addContact(ContactFormInput(
      name: 'Sample Person',
      phoneNumber: '+1 555 010 1234',
      categoryId: custom.id,
      relationship: 'Friend',
    ));
    await state.updateSettings({'ui.default_theme': 'dark'});

    await state.clearAllLocalData();

    expect(state.contacts, isEmpty);
    expect(state.callHistory, isEmpty);
    expect(state.categories.any((c) => c.name == 'Custom Group'), isFalse);
    expect(state.settings['ui.default_theme'], 'light');
    expect(state.backendSyncEnabled, isFalse);
  });

  test('moves contact between categories and persists custom group order',
      () async {
    final store = InMemoryLocalDatabaseStore();
    final state = AppState(localStore: store);

    final a = await state.addContact(const ContactFormInput(
      name: 'Alpha Contact',
      phoneNumber: '+1 555 001 0001',
      categoryId: 1,
      relationship: 'Sibling',
    ));
    final b = await state.addContact(const ContactFormInput(
      name: 'Beta Contact',
      phoneNumber: '+1 555 001 0002',
      categoryId: 1,
      relationship: 'Parent',
    ));

    // Reorder Beta ahead of Alpha inside Family
    await state.reorderGroupContacts(1, [b.id, a.id]);
    expect(state.filterContacts(categoryId: 1).first.id, b.id);

    // Move Alpha into Medical (categoryId: 2)
    await state.moveContactToCategory(a.id, 2);
    expect(state.findContactById(a.id)?.categoryName, 'Medical');

    // Verify both changes persisted across simulated restart
    final reloaded = AppState(localStore: store);
    await reloaded.loadFromLocalDatabase();
    expect(reloaded.findContactById(a.id)?.categoryName, 'Medical');
    expect(reloaded.findContactById(b.id)?.priorityOrder, 1);
  });
}
