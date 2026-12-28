import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/calling_service.dart';
import '../services/local_store.dart';
import '../services/phone_validator.dart';

enum ContactSortOrder { alphabetical, recentlyAdded }

class AppState extends ChangeNotifier {
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/api/v1',
  );

  final ApiClient api;
  final CallingService callingService;
  final LocalDatabaseStore localStore;

  bool isLoading = false;
  bool backendOnline = false;
  String databaseMode = 'local-db';
  String? lastError;

  // Optional local passcode gate
  bool isUnlocked = true;
  String localPasscode = '1234';

  // Data collections
  List<ContactCategory> categories = [];
  List<Contact> contacts = [];
  List<CallHistoryEntry> callHistory = [];
  DashboardSummary? dashboard;
  Map<String, String> settings = {};

  // Local database ID counters (starts with no pre-populated phone numbers)
  int _nextLocalContactId = 1;
  int _nextLocalCategoryId = 9;
  int _nextLocalCallId = 1;

  // Pre-indexed lowercase search cache for instant (<100ms) contact search
  final Map<int, String> _searchIndex = {};

  // Performance diagnostics (PRD v2.0)
  int startupMs = 0;
  int localLoadMs = 0;
  double lastSearchMs = 0;
  int localStorageBytes = 0;

  AppState({
    ApiClient? apiClient,
    CallingService? callingService,
    LocalDatabaseStore? localStore,
  })  : api = apiClient ?? ApiClient(baseUrl: defaultApiBaseUrl),
        callingService = callingService ?? CallingService(),
        localStore = localStore ?? createPlatformLocalStore() {
    _seedDefaultCategoriesAndSettings();
  }

  void _seedDefaultCategoriesAndSettings() {
    if (categories.isEmpty) {
      categories = const [
        ContactCategory(
            id: 1,
            name: 'Family',
            description: 'Immediate and extended family members',
            colorHex: '#0F766E',
            iconName: 'family_restroom',
            system: true),
        ContactCategory(
            id: 2,
            name: 'Medical',
            description: 'Doctors, hospitals, clinics, and ambulance services',
            colorHex: '#DC2626',
            iconName: 'local_hospital',
            system: true),
        ContactCategory(
            id: 3,
            name: 'Police & Security',
            description: 'Local police stations and security contacts',
            colorHex: '#1D4ED8',
            iconName: 'shield',
            system: true),
        ContactCategory(
            id: 4,
            name: 'Fire & Rescue',
            description: 'Fire department and rescue services',
            colorHex: '#EA580C',
            iconName: 'local_fire_department',
            system: true),
        ContactCategory(
            id: 5,
            name: 'Workplace',
            description: 'Office security, HR, and colleagues',
            colorHex: '#4338CA',
            iconName: 'business',
            system: true),
        ContactCategory(
            id: 6,
            name: 'Neighbors',
            description: 'Trusted nearby residents and building managers',
            colorHex: '#0369A1',
            iconName: 'home',
            system: true),
        ContactCategory(
            id: 7,
            name: 'Utilities',
            description: 'Electricity, gas, water, and roadside assistance',
            colorHex: '#CA8A04',
            iconName: 'build',
            system: true),
        ContactCategory(
            id: 8,
            name: 'Other',
            description: 'Personal or miscellaneous emergency contacts',
            colorHex: '#475569',
            iconName: 'label',
            system: true),
      ];
    }

    if (settings.isEmpty) {
      settings = {
        'app.name': 'Kawach 360',
        'app.version': '2.0.0',
        'backend.sync_enabled': 'false',
        'sms.default_message': 'Want help!',
        'calling.mobile_method': 'NATIVE_DIALER',
        'calling.desktop_method': 'TEL_LINK',
        'calling.web_method': 'TEL_LINK',
        'calling.sip_prefix': 'sip:',
        'calling.confirm_before_call': 'true',
        'security.login_enabled': 'false',
        'ui.default_theme': 'light',
        'ui.compact_cards': 'false',
        'backup.include_call_history': 'true',
      };
    }
  }

  String get apiBaseUrl => api.baseUrl;
  String get defaultEmergencyMessage {
    final val = (settings['sms.default_message'] ?? '').trim();
    return val.isEmpty ? 'Want help!' : val;
  }
  bool get backendSyncEnabled =>
      (settings['backend.sync_enabled'] ?? 'false').toLowerCase() == 'true';
  bool get confirmBeforeCall =>
      (settings['calling.confirm_before_call'] ?? 'true').toLowerCase() ==
      'true';
  bool get compactCards =>
      (settings['ui.compact_cards'] ?? 'false').toLowerCase() == 'true';
  bool get loginEnabled =>
      (settings['security.login_enabled'] ?? 'false').toLowerCase() == 'true';

  ThemeMode get themeMode {
    switch ((settings['ui.default_theme'] ?? 'light').toLowerCase()) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  String get currentPlatformCode => detectPlatformCode();

  String get activeCallingMethod {
    final platform = currentPlatformCode;
    if (platform == 'ANDROID' || platform == 'IOS') {
      return settings['calling.mobile_method'] ?? 'NATIVE_DIALER';
    }
    if (platform == 'WEB') {
      return settings['calling.web_method'] ?? 'TEL_LINK';
    }
    return settings['calling.desktop_method'] ?? 'TEL_LINK';
  }

  /// Offline-first startup: loads ONLY from local storage so the dashboard
  /// renders instantly without ever waiting on a backend server.
  Future<void> initialize() async {
    final sw = Stopwatch()..start();
    await loadFromLocalDatabase();
    if (loginEnabled) {
      isUnlocked = false;
    }
    sw.stop();
    startupMs = sw.elapsedMilliseconds;
    notifyListeners();

    // Only contact the optional backend if the user explicitly opted in.
    if (backendSyncEnabled) {
      await refreshAll();
    }
  }

  /// Loads persisted categories, contacts, call history, and settings from the
  /// on-device local database (localStorage on web, JSON file on desktop/mobile).
  Future<void> loadFromLocalDatabase() async {
    final sw = Stopwatch()..start();
    final raw = await localStore.readRaw();
    if (raw == null || raw.trim().isEmpty) {
      localStorageBytes = 0;
      _recomputeLocalDashboard();
      sw.stop();
      localLoadMs = sw.elapsedMilliseconds;
      return;
    }
    localStorageBytes = utf8.encode(raw).length;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final savedCats = (map['categories'] as List<dynamic>? ?? [])
          .map((e) => ContactCategory.fromJson(e as Map<String, dynamic>))
          .toList();
      if (savedCats.isNotEmpty) {
        categories = savedCats;
      }
      contacts = (map['contacts'] as List<dynamic>? ?? [])
          .map((e) => Contact.fromJson(e as Map<String, dynamic>))
          .toList();
      callHistory = (map['callHistory'] as List<dynamic>? ?? [])
          .map((e) => CallHistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      final savedSettings = map['settings'] as Map<String, dynamic>?;
      if (savedSettings != null && savedSettings.isNotEmpty) {
        settings = {
          ...settings,
          ...savedSettings.map((k, v) => MapEntry(k, v?.toString() ?? '')),
        };
      }
      _nextLocalContactId = _maxId(contacts.map((c) => c.id)) + 1;
      _nextLocalCategoryId = _maxId(categories.map((c) => c.id)) + 1;
      if (_nextLocalCategoryId < 9) _nextLocalCategoryId = 9;
      _nextLocalCallId = _maxId(callHistory.map((h) => h.id)) + 1;
    } catch (_) {}
    _recomputeLocalDashboard();
    sw.stop();
    localLoadMs = sw.elapsedMilliseconds;
    notifyListeners();
  }

  Future<void> _persistToLocalDatabase() async {
    final payload = {
      'schemaVersion': '2.0',
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'contacts': contacts.map((c) => c.toJson()).toList(),
      'callHistory': callHistory.map((h) => h.toJson()).toList(),
      'settings': settings,
    };
    final encoded = jsonEncode(payload);
    localStorageBytes = utf8.encode(encoded).length;
    await localStore.writeRaw(encoded);
  }

  int _maxId(Iterable<int> ids) {
    int max = 0;
    for (final id in ids) {
      if (id > max) max = id;
    }
    return max;
  }

  bool unlock(String passcode) {
    if (passcode.trim() == localPasscode) {
      isUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockApp() {
    if (loginEnabled) {
      isUnlocked = false;
      notifyListeners();
    }
  }

  Future<BackendHealth> configureAndTestConnection(
      String newBaseUrl, String newApiKey) async {
    api.baseUrl = newBaseUrl.trim();
    api.apiKey = newApiKey.trim();
    final health = await api.checkHealth();
    backendOnline = health.online;
    databaseMode = health.online ? health.databaseMode : 'local-db';
    if (health.online) {
      settings = {...settings, 'backend.sync_enabled': 'true'};
      await refreshAll();
    } else {
      notifyListeners();
    }
    return health;
  }

  Future<void> setBackendSyncEnabled(bool enabled) async {
    settings = {...settings, 'backend.sync_enabled': '$enabled'};
    if (!enabled) {
      backendOnline = false;
      databaseMode = 'local-db';
    }
    await _persistToLocalDatabase();
    notifyListeners();
    if (enabled) {
      await refreshAll();
    }
  }

  Future<void> refreshAll() async {
    lastError = null;
    if (!backendSyncEnabled) {
      backendOnline = false;
      databaseMode = 'local-db';
      _recomputeLocalDashboard();
      notifyListeners();
      return;
    }

    isLoading = true;
    notifyListeners();

    final health = await api.checkHealth();
    backendOnline = health.online;
    databaseMode = health.online ? health.databaseMode : 'local-db';

    if (backendOnline) {
      try {
        final results = await Future.wait([
          api.fetchCategories(),
          api.fetchContacts(),
          api.fetchCallHistory(),
          api.fetchSettings(),
          api.fetchDashboardSummary(),
        ]);
        categories = results[0] as List<ContactCategory>;
        contacts = results[1] as List<Contact>;
        callHistory = results[2] as List<CallHistoryEntry>;
        settings = results[3] as Map<String, String>;
        dashboard = results[4] as DashboardSummary;
        _nextLocalContactId = _maxId(contacts.map((c) => c.id)) + 1;
        _nextLocalCategoryId = _maxId(categories.map((c) => c.id)) + 1;
        if (_nextLocalCategoryId < 9) _nextLocalCategoryId = 9;
        _nextLocalCallId = _maxId(callHistory.map((h) => h.id)) + 1;
        await _persistToLocalDatabase();
      } catch (e) {
        lastError = e.toString();
        _recomputeLocalDashboard();
      }
    } else {
      _recomputeLocalDashboard();
    }

    isLoading = false;
    notifyListeners();
  }

  void _rebuildSearchIndex() {
    _searchIndex.clear();
    for (final c in contacts) {
      _searchIndex[c.id] = [
        c.name,
        c.phoneNumber,
        PhoneValidator.toDialable(c.phoneNumber),
        c.altPhoneNumber ?? '',
        c.relationship,
        c.categoryName,
        c.address ?? '',
        c.description ?? '',
      ].join('\n').toLowerCase();
    }
  }

  void _recomputeLocalDashboard() {
    _rebuildSearchIndex();
    final counts = <int, int>{};
    for (final c in contacts) {
      counts[c.categoryId] = (counts[c.categoryId] ?? 0) + 1;
    }
    final summaryItems = categories
        .where((cat) => (counts[cat.id] ?? 0) > 0)
        .map((cat) => CategorySummaryItem(
              categoryId: cat.id,
              categoryName: cat.name,
              colorHex: cat.colorHex,
              iconName: cat.iconName,
              count: counts[cat.id] ?? 0,
            ))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final recentContacts = [...contacts]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recentCalls = [...callHistory]
      ..sort((a, b) => b.calledAt.compareTo(a.calledAt));

    categories = categories
        .map((cat) => ContactCategory(
              id: cat.id,
              name: cat.name,
              description: cat.description,
              colorHex: cat.colorHex,
              iconName: cat.iconName,
              conferenceLink: cat.conferenceLink,
              system: cat.system,
              contactCount: counts[cat.id] ?? 0,
            ))
        .toList();

    dashboard = DashboardSummary(
      totalContacts: contacts.length,
      totalCategories: categories.length,
      totalCalls: callHistory.length,
      categorySummary: summaryItems,
      recentlyAddedContacts: recentContacts.take(5).toList(),
      recentlyCalledContacts: recentCalls.take(5).toList(),
    );
  }

  List<Contact> get favoriteContacts =>
      contacts.where((c) => c.favorite).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Returns contacts that share the same normalized primary phone number or
  /// case-insensitive name, used to warn against accidental duplicate entries.
  List<Contact> findDuplicates({
    required String name,
    required String phoneNumber,
    int? excludeId,
  }) {
    final normalizedName = name.trim().toLowerCase();
    final normalizedPhone = PhoneValidator.toDialable(phoneNumber);
    return contacts.where((c) {
      if (excludeId != null && c.id == excludeId) return false;
      final sameName = normalizedName.isNotEmpty &&
          c.name.trim().toLowerCase() == normalizedName;
      final samePhone = normalizedPhone.length >= 3 &&
          PhoneValidator.toDialable(c.phoneNumber) == normalizedPhone;
      return sameName || samePhone;
    }).toList();
  }

  List<Contact> filterContacts({
    String query = '',
    int? categoryId,
    bool favoritesOnly = false,
    ContactSortOrder sortOrder = ContactSortOrder.alphabetical,
  }) {
    final sw = Stopwatch()..start();
    final q = query.trim().toLowerCase();
    final results = contacts.where((c) {
      if (categoryId != null && c.categoryId != categoryId) return false;
      if (favoritesOnly && !c.favorite) return false;
      if (q.isEmpty) return true;
      final indexed = _searchIndex[c.id] ?? c.name.toLowerCase();
      return indexed.contains(q);
    }).toList()
      ..sort((a, b) {
        if (sortOrder == ContactSortOrder.recentlyAdded) {
          return b.createdAt.compareTo(a.createdAt);
        }
        // Inside a specific group, honor custom drag-and-drop priority order
        if (categoryId != null && a.priorityOrder != b.priorityOrder) {
          return a.priorityOrder.compareTo(b.priorityOrder);
        }
        if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    sw.stop();
    lastSearchMs = sw.elapsedMicroseconds / 1000.0;
    return results;
  }

  /// Clears all locally saved contacts, call history, custom categories, and
  /// resets settings to clean offline-first defaults.
  Future<void> clearAllLocalData() async {
    contacts = [];
    callHistory = [];
    categories = [];
    settings = {};
    _nextLocalContactId = 1;
    _nextLocalCategoryId = 9;
    _nextLocalCallId = 1;
    backendOnline = false;
    databaseMode = 'local-db';
    _seedDefaultCategoriesAndSettings();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  Contact? findContactById(int id) {
    for (final c in contacts) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<CallHistoryEntry> historyForContact(int contactId) {
    return callHistory.where((h) => h.contactId == contactId).toList()
      ..sort((a, b) => b.calledAt.compareTo(a.calledAt));
  }

  Future<Contact> addContact(ContactFormInput input) async {
    final phoneErr = PhoneValidator.validate(input.phoneNumber, required: true);
    if (phoneErr != null) throw ApiException(400, phoneErr);
    final altErr =
        PhoneValidator.validate(input.altPhoneNumber, required: false);
    if (altErr != null) throw ApiException(400, altErr);

    if (backendOnline) {
      final created = await api.createContact(input);
      await refreshAll();
      return created;
    }

    final cat = categories.firstWhere((c) => c.id == input.categoryId,
        orElse: () => categories.first);
    final now = DateTime.now();
    final created = Contact(
      id: _nextLocalContactId++,
      name: input.name.trim(),
      phoneNumber: input.phoneNumber.trim(),
      altPhoneNumber: (input.altPhoneNumber ?? '').trim().isEmpty
          ? null
          : input.altPhoneNumber!.trim(),
      categoryId: cat.id,
      categoryName: cat.name,
      categoryColorHex: cat.colorHex,
      categoryIconName: cat.iconName,
      relationship: input.relationship.trim(),
      address: (input.address ?? '').trim().isEmpty ? null : input.address!.trim(),
      description: (input.description ?? '').trim().isEmpty
          ? null
          : input.description!.trim(),
      favorite: input.favorite,
      createdAt: now,
      updatedAt: now,
    );
    contacts = [...contacts, created];
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
    return created;
  }

  Future<Contact> updateContact(int id, ContactFormInput input) async {
    final phoneErr = PhoneValidator.validate(input.phoneNumber, required: true);
    if (phoneErr != null) throw ApiException(400, phoneErr);
    final altErr =
        PhoneValidator.validate(input.altPhoneNumber, required: false);
    if (altErr != null) throw ApiException(400, altErr);

    if (backendOnline) {
      final updated = await api.updateContact(id, input);
      await refreshAll();
      return updated;
    }

    final cat = categories.firstWhere((c) => c.id == input.categoryId,
        orElse: () => categories.first);
    final idx = contacts.indexWhere((c) => c.id == id);
    if (idx == -1) throw const ApiException(404, 'Contact not found');
    final existing = contacts[idx];
    final updated = Contact(
      id: id,
      name: input.name.trim(),
      phoneNumber: input.phoneNumber.trim(),
      altPhoneNumber: (input.altPhoneNumber ?? '').trim().isEmpty
          ? null
          : input.altPhoneNumber!.trim(),
      categoryId: cat.id,
      categoryName: cat.name,
      categoryColorHex: cat.colorHex,
      categoryIconName: cat.iconName,
      relationship: input.relationship.trim(),
      address: (input.address ?? '').trim().isEmpty ? null : input.address!.trim(),
      description: (input.description ?? '').trim().isEmpty
          ? null
          : input.description!.trim(),
      favorite: input.favorite,
      priorityOrder: existing.priorityOrder,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    contacts = [...contacts]..[idx] = updated;
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
    return updated;
  }

  Future<void> deleteContact(int id) async {
    if (backendOnline) {
      await api.deleteContact(id);
      await refreshAll();
      return;
    }
    contacts = contacts.where((c) => c.id != id).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  /// Reassigns a contact to another relationship category/group (used by drag-and-drop).
  Future<Contact> moveContactToCategory(int contactId, int newCategoryId) async {
    final existing = findContactById(contactId);
    if (existing == null) {
      throw const ApiException(404, 'Contact not found');
    }
    if (existing.categoryId == newCategoryId) return existing;

    final input = ContactFormInput(
      name: existing.name,
      phoneNumber: existing.phoneNumber,
      altPhoneNumber: existing.altPhoneNumber,
      categoryId: newCategoryId,
      relationship: existing.relationship,
      address: existing.address,
      description: existing.description,
      favorite: existing.favorite,
    );
    return updateContact(contactId, input);
  }

  /// Saves drag-and-drop priority ordering for contacts inside a category group.
  Future<void> reorderGroupContacts(
    int categoryId,
    List<int> orderedContactIds,
  ) async {
    final orderMap = <int, int>{};
    for (int i = 0; i < orderedContactIds.length; i++) {
      orderMap[orderedContactIds[i]] = i + 1;
    }
    contacts = contacts.map((c) {
      if (c.categoryId != categoryId) return c;
      final newOrder = orderMap[c.id];
      if (newOrder == null) return c;
      return Contact(
        id: c.id,
        name: c.name,
        phoneNumber: c.phoneNumber,
        altPhoneNumber: c.altPhoneNumber,
        categoryId: c.categoryId,
        categoryName: c.categoryName,
        categoryColorHex: c.categoryColorHex,
        categoryIconName: c.categoryIconName,
        relationship: c.relationship,
        address: c.address,
        description: c.description,
        favorite: c.favorite,
        priorityOrder: newOrder,
        createdAt: c.createdAt,
        updatedAt: c.updatedAt,
      );
    }).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  Future<ContactCategory> addCategory(
    String name,
    String description,
    String colorHex, {
    String? conferenceLink,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ApiException(400, 'Category / group name is required.');
    }
    final linkErr = CallingService.validateConferenceLink(conferenceLink);
    if (linkErr != null) {
      throw ApiException(400, linkErr);
    }
    final normalizedLink =
        (conferenceLink == null || conferenceLink.trim().isEmpty)
            ? null
            : conferenceLink.trim();
    if (backendOnline) {
      final created = await api.createCategory(
        name: trimmedName,
        description: description.trim().isEmpty ? null : description.trim(),
        colorHex: colorHex,
        conferenceLink: normalizedLink,
      );
      await refreshAll();
      return created;
    }
    if (categories
        .any((c) => c.name.toLowerCase() == trimmedName.toLowerCase())) {
      throw ApiException(409, 'Category already exists: $trimmedName');
    }
    final created = ContactCategory(
      id: _nextLocalCategoryId++,
      name: trimmedName,
      description: description.trim().isEmpty ? null : description.trim(),
      colorHex: colorHex,
      iconName: 'label',
      conferenceLink: normalizedLink,
      system: false,
    );
    categories = [...categories, created];
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
    return created;
  }

  Future<ContactCategory> updateCategory(
    int id, {
    required String name,
    String description = '',
    required String colorHex,
    String? conferenceLink,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const ApiException(400, 'Category / group name is required.');
    }
    final linkErr = CallingService.validateConferenceLink(conferenceLink);
    if (linkErr != null) {
      throw ApiException(400, linkErr);
    }
    final normalizedLink =
        (conferenceLink == null || conferenceLink.trim().isEmpty)
            ? null
            : conferenceLink.trim();
    final idx = categories.indexWhere((c) => c.id == id);
    if (idx == -1) {
      throw const ApiException(404, 'Category not found.');
    }
    final existing = categories[idx];
    if (backendOnline) {
      final updated = await api.updateCategory(
        id: id,
        name: trimmedName,
        description: description.trim().isEmpty ? null : description.trim(),
        colorHex: colorHex,
        iconName: existing.iconName,
        conferenceLink: normalizedLink,
      );
      await refreshAll();
      return updated;
    }
    final duplicate = categories.any(
      (c) => c.id != id && c.name.toLowerCase() == trimmedName.toLowerCase(),
    );
    if (duplicate) {
      throw ApiException(409, 'Category already exists: $trimmedName');
    }
    final updated = ContactCategory(
      id: existing.id,
      name: trimmedName,
      description: description.trim().isEmpty ? null : description.trim(),
      colorHex: colorHex,
      iconName: existing.iconName,
      conferenceLink: normalizedLink,
      system: existing.system,
      contactCount: existing.contactCount,
    );
    categories = [...categories]..[idx] = updated;
    // Propagate updated group name and color to all contacts in this category.
    contacts = contacts.map((c) {
      if (c.categoryId != id) return c;
      return Contact(
        id: c.id,
        name: c.name,
        phoneNumber: c.phoneNumber,
        altPhoneNumber: c.altPhoneNumber,
        categoryId: c.categoryId,
        categoryName: updated.name,
        categoryColorHex: updated.colorHex,
        categoryIconName: updated.iconName,
        relationship: c.relationship,
        address: c.address,
        description: c.description,
        favorite: c.favorite,
        priorityOrder: c.priorityOrder,
        createdAt: c.createdAt,
        updatedAt: c.updatedAt,
      );
    }).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
    return updated;
  }

  Future<void> deleteCategory(int id) async {
    if (backendOnline) {
      await api.deleteCategory(id);
      await refreshAll();
      return;
    }
    final inUse = contacts.any((c) => c.categoryId == id);
    if (inUse) {
      throw const ApiException(
          409, 'Cannot delete category while contacts are assigned to it.');
    }
    categories = categories.where((c) => c.id != id).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  /// Initiates ONE user-triggered call to a single contact number.
  Future<CallOutcome> callSingleContact(
    Contact contact, {
    bool useAlternativeNumber = false,
    String? notes,
  }) async {
    final targetNumber =
        useAlternativeNumber ? contact.altPhoneNumber : contact.phoneNumber;
    if (targetNumber == null || targetNumber.trim().isEmpty) {
      throw const ApiException(
          400, 'Selected phone number is not available.');
    }

    final platform = currentPlatformCode;
    final preferredMethod = activeCallingMethod;
    String method = preferredMethod;
    String dialUri = callingService.buildDialUri(
      phoneNumber: targetNumber,
      callingMethod: method,
      sipPrefix: settings['calling.sip_prefix'] ?? 'sip:',
    );
    int? callHistoryId;

    if (backendOnline) {
      final response = await api.initiateSingleCall(
        contactId: contact.id,
        platform: platform,
        preferredMethod: preferredMethod,
        useAlternativeNumber: useAlternativeNumber,
        notes: notes,
      );
      callHistoryId = (response['callHistoryId'] as num?)?.toInt();
      method = response['callingMethod'] as String? ?? method;
      dialUri = response['dialUri'] as String? ?? dialUri;
    } else {
      callHistoryId = _nextLocalCallId++;
      callHistory = [
        CallHistoryEntry(
          id: callHistoryId,
          contactId: contact.id,
          contactName: contact.name,
          phoneNumber: targetNumber,
          calledAt: DateTime.now(),
          platform: platform,
          callingMethod: method,
          callStatus: 'INITIATED',
          notes: notes,
        ),
        ...callHistory,
      ];
    }

    final launchResult = await callingService.launchSingleCall(
      dialUri: dialUri,
      phoneNumber: targetNumber,
      callingMethod: method,
    );

    final combinedNotes = (notes != null && notes.trim().isNotEmpty)
        ? '${notes.trim()} • ${launchResult.message}'
        : launchResult.message;

    if (backendOnline && callHistoryId != null) {
      try {
        await api.updateCallStatus(
            callHistoryId, launchResult.status, combinedNotes);
      } catch (_) {}
      await refreshAll();
    } else if (callHistoryId != null) {
      callHistory = callHistory.map((h) {
        if (h.id != callHistoryId) return h;
        return CallHistoryEntry(
          id: h.id,
          contactId: h.contactId,
          contactName: h.contactName,
          phoneNumber: h.phoneNumber,
          calledAt: h.calledAt,
          platform: h.platform,
          callingMethod: h.callingMethod,
          callStatus: launchResult.status,
          notes: combinedNotes,
        );
      }).toList();
      _recomputeLocalDashboard();
      await _persistToLocalDatabase();
      notifyListeners();
    }

    return CallOutcome(
      callHistoryId: callHistoryId,
      phoneNumber: targetNumber,
      contactName: contact.name,
      platform: platform,
      callingMethod: method,
      callStatus: launchResult.status,
      message: launchResult.message,
      dialUri: dialUri,
    );
  }

  /// Launches the group's configured 1-click conference bridge/room link,
  /// copies a ready-to-share invite containing all group member numbers,
  /// and logs the conference session in call_history.
  Future<CallOutcome> startConferenceBridgeCall(
    ContactCategory category,
    List<Contact> members,
  ) async {
    final link = (category.conferenceLink ?? '').trim();
    if (link.isEmpty) {
      throw const ApiException(
        400,
        'Configure a conference bridge or meeting link for this group first.',
      );
    }
    final validationError = CallingService.validateConferenceLink(link);
    if (validationError != null) {
      throw ApiException(400, validationError);
    }

    final invite = callingService.buildConferenceInviteText(
      groupName: category.name,
      conferenceLink: link,
      members: members
          .map((c) => (name: c.name, phoneNumber: c.phoneNumber))
          .toList(),
    );
    final method = callingService.methodForConferenceLink(link);
    final platform = currentPlatformCode;
    final launchResult = await callingService.launchConferenceBridge(
      conferenceLink: link,
      inviteText: invite,
    );

    final notes =
        'Conference bridge: ${category.name} (${members.length} member(s)) • $link • ${launchResult.message}';
    final backendPhone = members.isNotEmpty
        ? members.first.phoneNumber
        : (link.replaceAll(RegExp(r'[^0-9+]'), '').length >= 3
            ? link.replaceAll(RegExp(r'[^0-9+]'), '').substring(
                  0,
                  link.replaceAll(RegExp(r'[^0-9+]'), '').length.clamp(0, 15),
                )
            : '000');
    final label = '${category.name} (Conference)';
    int? historyId;

    if (backendOnline) {
      try {
        final logged = await api.recordCallHistory(
          contactName: label,
          phoneNumber: backendPhone,
          platform: platform,
          callingMethod: method,
          callStatus: launchResult.status,
          notes: notes,
        );
        historyId = logged.id;
      } catch (_) {}
      await refreshAll();
    } else {
      historyId = _nextLocalCallId++;
      callHistory = [
        CallHistoryEntry(
          id: historyId,
          contactName: label,
          phoneNumber: link,
          calledAt: DateTime.now(),
          platform: platform,
          callingMethod: method,
          callStatus: launchResult.status,
          notes: notes,
        ),
        ...callHistory,
      ];
      _recomputeLocalDashboard();
      await _persistToLocalDatabase();
      notifyListeners();
    }

    return CallOutcome(
      callHistoryId: historyId,
      phoneNumber: link,
      contactName: label,
      platform: platform,
      callingMethod: method,
      callStatus: launchResult.status,
      message: launchResult.message,
      dialUri: link,
    );
  }

  /// Opens the native SMS composer pre-filled with every contact number in the
  /// group and the user's emergency message (defaults to "Want help!").
  Future<CallOutcome> sendGroupSms(
    ContactCategory category,
    List<Contact> members, {
    String? customMessage,
  }) async {
    final platform = currentPlatformCode;
    final phoneNumbers = members.map((c) => c.phoneNumber).toList();
    final trimmed = (customMessage ?? '').trim();
    final body = trimmed.isEmpty ? defaultEmergencyMessage : trimmed;

    final launchResult = await callingService.launchGroupSms(
      phoneNumbers: phoneNumbers,
      body: body,
      platform: platform,
    );

    final label = '${category.name} (Group SMS)';
    final notes =
        'Message: "$body" • ${members.length} recipient(s) • ${launchResult.message}';
    int? historyId;

    if (backendOnline && members.isNotEmpty) {
      try {
        final logged = await api.recordCallHistory(
          contactName: label,
          phoneNumber: members.first.phoneNumber,
          platform: platform,
          callingMethod: 'MANUAL_COPY',
          callStatus: launchResult.status,
          notes: notes,
        );
        historyId = logged.id;
      } catch (_) {}
      await refreshAll();
    } else {
      historyId = _nextLocalCallId++;
      callHistory = [
        CallHistoryEntry(
          id: historyId,
          contactName: label,
          phoneNumber: '${members.length} recipients',
          calledAt: DateTime.now(),
          platform: platform,
          callingMethod: 'MANUAL_COPY',
          callStatus: launchResult.status,
          notes: notes,
        ),
        ...callHistory,
      ];
      _recomputeLocalDashboard();
      await _persistToLocalDatabase();
      notifyListeners();
    }

    return CallOutcome(
      callHistoryId: historyId,
      phoneNumber: '${members.length} recipients',
      contactName: label,
      platform: platform,
      callingMethod: 'GROUP_SMS',
      callStatus: launchResult.status,
      message: launchResult.message,
      dialUri: callingService.buildGroupSmsUri(
        phoneNumbers: phoneNumbers,
        body: body,
        platform: platform,
      ),
    );
  }

  /// Opens the native SMS composer for one individual contact with the
  /// default or custom emergency message.
  Future<CallOutcome> sendSingleSms(
    Contact contact, {
    bool useAlternativeNumber = false,
    String? customMessage,
  }) async {
    final targetNumber =
        useAlternativeNumber ? contact.altPhoneNumber : contact.phoneNumber;
    if (targetNumber == null || targetNumber.trim().isEmpty) {
      throw const ApiException(
          400, 'Selected phone number is not available.');
    }
    final platform = currentPlatformCode;
    final trimmed = (customMessage ?? '').trim();
    final body = trimmed.isEmpty ? defaultEmergencyMessage : trimmed;
    final launchResult = await callingService.launchGroupSms(
      phoneNumbers: [targetNumber],
      body: body,
      platform: platform,
    );

    final notes = 'Message: "$body" • ${launchResult.message}';
    int? historyId;
    if (backendOnline) {
      try {
        final logged = await api.recordCallHistory(
          contactId: contact.id,
          contactName: contact.name,
          phoneNumber: targetNumber,
          platform: platform,
          callingMethod: 'MANUAL_COPY',
          callStatus: launchResult.status,
          notes: notes,
        );
        historyId = logged.id;
      } catch (_) {}
      await refreshAll();
    } else {
      historyId = _nextLocalCallId++;
      callHistory = [
        CallHistoryEntry(
          id: historyId,
          contactId: contact.id,
          contactName: contact.name,
          phoneNumber: targetNumber,
          calledAt: DateTime.now(),
          platform: platform,
          callingMethod: 'MANUAL_COPY',
          callStatus: launchResult.status,
          notes: notes,
        ),
        ...callHistory,
      ];
      _recomputeLocalDashboard();
      await _persistToLocalDatabase();
      notifyListeners();
    }

    return CallOutcome(
      callHistoryId: historyId,
      phoneNumber: targetNumber,
      contactName: contact.name,
      platform: platform,
      callingMethod: 'SMS',
      callStatus: launchResult.status,
      message: launchResult.message,
      dialUri: callingService.buildGroupSmsUri(
        phoneNumbers: [targetNumber],
        body: body,
        platform: platform,
      ),
    );
  }

  Future<void> updateCallStatus(int id, String status, {String? notes}) async {
    if (backendOnline) {
      await api.updateCallStatus(id, status, notes);
      await refreshAll();
      return;
    }
    callHistory = callHistory.map((h) {
      if (h.id != id) return h;
      return CallHistoryEntry(
        id: h.id,
        contactId: h.contactId,
        contactName: h.contactName,
        phoneNumber: h.phoneNumber,
        calledAt: h.calledAt,
        platform: h.platform,
        callingMethod: h.callingMethod,
        callStatus: status,
        notes: notes ?? h.notes,
      );
    }).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  Future<void> deleteCallHistoryEntry(int id) async {
    if (backendOnline) {
      await api.deleteCallHistory(id);
      await refreshAll();
      return;
    }
    callHistory = callHistory.where((h) => h.id != id).toList();
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
  }

  Future<void> updateSettings(Map<String, String> updates) async {
    if (backendOnline) {
      settings = await api.updateSettings(updates);
      await _persistToLocalDatabase();
      notifyListeners();
      return;
    }
    settings = {...settings, ...updates};
    await _persistToLocalDatabase();
    notifyListeners();
  }

  Future<String> exportBackupJson({bool includeCallHistory = true}) async {
    if (backendOnline) {
      final payload =
          await api.exportBackup(includeCallHistory: includeCallHistory);
      return const JsonEncoder.withIndent('  ').convert(payload);
    }
    final payload = {
      'schemaVersion': '1.0',
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'databaseMode': 'offline',
      'categories': categories
          .map((c) => {
                'name': c.name,
                'description': c.description,
                'colorHex': c.colorHex,
                'iconName': c.iconName,
                'conferenceLink': c.conferenceLink,
                'system': c.system,
              })
          .toList(),
      'contacts': contacts
          .map((c) => {
                'name': c.name,
                'phoneNumber': c.phoneNumber,
                'altPhoneNumber': c.altPhoneNumber,
                'categoryName': c.categoryName,
                'relationship': c.relationship,
                'address': c.address,
                'description': c.description,
                'favorite': c.favorite,
              })
          .toList(),
      'settings': settings.entries
          .map((e) => {
                'settingKey': e.key,
                'settingValue': e.value,
                'valueType': 'STRING',
              })
          .toList(),
      'callHistory': includeCallHistory
          ? callHistory
              .map((h) => {
                    'contactName': h.contactName,
                    'phoneNumber': h.phoneNumber,
                    'calledAt': h.calledAt.toUtc().toIso8601String(),
                    'platform': h.platform,
                    'callingMethod': h.callingMethod,
                    'callStatus': h.callStatus,
                    'notes': h.notes,
                  })
              .toList()
          : [],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<BackupRestoreResult> restoreBackupJson(String jsonText,
      {bool replaceExisting = false}) async {
    final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
    if (backendOnline) {
      final result =
          await api.restoreBackup(decoded, replaceExisting: replaceExisting);
      await refreshAll();
      return result;
    }

    if (replaceExisting) {
      contacts = [];
      callHistory = [];
    }
    int contactsRestored = 0;
    int contactsSkipped = 0;
    final list = decoded['contacts'] as List<dynamic>? ?? [];
    for (final raw in list) {
      final map = raw as Map<String, dynamic>;
      final name = (map['name'] as String? ?? '').trim();
      final phone = (map['phoneNumber'] as String? ?? '').trim();
      if (name.isEmpty || PhoneValidator.validate(phone) != null) {
        contactsSkipped++;
        continue;
      }
      final catName = map['categoryName'] as String? ?? 'Other';
      final cat = categories.firstWhere(
        (c) => c.name.toLowerCase() == catName.toLowerCase(),
        orElse: () => categories.last,
      );
      final now = DateTime.now();
      contacts.add(Contact(
        id: _nextLocalContactId++,
        name: name,
        phoneNumber: phone,
        altPhoneNumber: map['altPhoneNumber'] as String?,
        categoryId: cat.id,
        categoryName: cat.name,
        categoryColorHex: cat.colorHex,
        categoryIconName: cat.iconName,
        relationship: map['relationship'] as String? ?? 'Contact',
        address: map['address'] as String?,
        description: map['description'] as String?,
        favorite: map['favorite'] as bool? ?? false,
        createdAt: now,
        updatedAt: now,
      ));
      contactsRestored++;
    }
    _recomputeLocalDashboard();
    await _persistToLocalDatabase();
    notifyListeners();
    return BackupRestoreResult(
      categoriesRestored: 0,
      contactsRestored: contactsRestored,
      contactsSkipped: contactsSkipped,
      settingsRestored: 0,
      callHistoryRestored: 0,
      mode: replaceExisting ? 'REPLACE' : 'MERGE',
    );
  }
}
