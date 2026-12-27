import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  String baseUrl;
  String apiKey;
  final http.Client _client;

  ApiClient({
    required this.baseUrl,
    this.apiKey = '',
    http.Client? client,
  }) : _client = client ?? http.Client();

  String get _normalizedBase {
    final trimmed = baseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (apiKey.trim().isNotEmpty) 'X-API-Key': apiKey.trim(),
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final parsed = Uri.parse('$_normalizedBase$path');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  Future<dynamic> _handleResponse(http.Response res) async {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }
    String message = 'Request failed (${res.statusCode})';
    if (res.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          message = decoded['message'] as String? ?? message;
        }
      } catch (_) {}
    }
    throw ApiException(res.statusCode, message);
  }

  Future<BackendHealth> checkHealth() async {
    try {
      final res = await _client
          .get(_uri('/health'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      final data = await _handleResponse(res) as Map<String, dynamic>;
      return BackendHealth(
        online: true,
        databaseMode: data['databaseMode'] as String? ?? 'postgres',
        version: data['version'] as String? ?? '1.0.0',
        message: 'Connected to backend API',
      );
    } catch (e) {
      return BackendHealth(
        online: false,
        databaseMode: 'offline',
        version: '1.0.0',
        message: e.toString(),
      );
    }
  }

  Future<DashboardSummary> fetchDashboardSummary() async {
    final res = await _client
        .get(_uri('/dashboard/summary'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return DashboardSummary.fromJson(data);
  }

  Future<List<ContactCategory>> fetchCategories() async {
    final res = await _client
        .get(_uri('/categories'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final list = await _handleResponse(res) as List<dynamic>;
    return list
        .map((e) => ContactCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ContactCategory> createCategory({
    required String name,
    String? description,
    String colorHex = '#1E40AF',
    String iconName = 'label',
    String? conferenceLink,
  }) async {
    final res = await _client
        .post(
          _uri('/categories'),
          headers: _headers,
          body: jsonEncode({
            'name': name,
            'description': description,
            'colorHex': colorHex,
            'iconName': iconName,
            'conferenceLink': conferenceLink,
          }),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return ContactCategory.fromJson(data);
  }

  Future<ContactCategory> updateCategory({
    required int id,
    required String name,
    String? description,
    String colorHex = '#1E40AF',
    String iconName = 'label',
    String? conferenceLink,
  }) async {
    final res = await _client
        .put(
          _uri('/categories/$id'),
          headers: _headers,
          body: jsonEncode({
            'name': name,
            'description': description,
            'colorHex': colorHex,
            'iconName': iconName,
            'conferenceLink': conferenceLink,
          }),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return ContactCategory.fromJson(data);
  }

  Future<void> deleteCategory(int id) async {
    final res = await _client
        .delete(_uri('/categories/$id'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    await _handleResponse(res);
  }

  Future<List<Contact>> fetchContacts({String? query, int? categoryId}) async {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) params['query'] = query.trim();
    if (categoryId != null) params['categoryId'] = '$categoryId';

    final res = await _client
        .get(_uri('/contacts', params), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final list = await _handleResponse(res) as List<dynamic>;
    return list
        .map((e) => Contact.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Contact> createContact(ContactFormInput input) async {
    final res = await _client
        .post(
          _uri('/contacts'),
          headers: _headers,
          body: jsonEncode(input.toJson()),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return Contact.fromJson(data);
  }

  Future<Contact> updateContact(int id, ContactFormInput input) async {
    final res = await _client
        .put(
          _uri('/contacts/$id'),
          headers: _headers,
          body: jsonEncode(input.toJson()),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return Contact.fromJson(data);
  }

  Future<void> deleteContact(int id) async {
    final res = await _client
        .delete(_uri('/contacts/$id'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    await _handleResponse(res);
  }

  Future<Map<String, dynamic>> initiateSingleCall({
    required int contactId,
    required String platform,
    String? preferredMethod,
    bool useAlternativeNumber = false,
    String? notes,
  }) async {
    final res = await _client
        .post(
          _uri('/contacts/$contactId/call'),
          headers: _headers,
          body: jsonEncode({
            'platform': platform,
            if (preferredMethod != null) 'preferredMethod': preferredMethod,
            'useAlternativeNumber': useAlternativeNumber,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          }),
        )
        .timeout(const Duration(seconds: 6));
    return await _handleResponse(res) as Map<String, dynamic>;
  }

  Future<List<CallHistoryEntry>> fetchCallHistory({String? query}) async {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) params['query'] = query.trim();

    final res = await _client
        .get(_uri('/call-history', params), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final list = await _handleResponse(res) as List<dynamic>;
    return list
        .map((e) => CallHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CallHistoryEntry>> fetchContactCallHistory(int contactId) async {
    final res = await _client
        .get(_uri('/contacts/$contactId/call-history'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final list = await _handleResponse(res) as List<dynamic>;
    return list
        .map((e) => CallHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CallHistoryEntry> recordCallHistory({
    int? contactId,
    required String contactName,
    required String phoneNumber,
    required String platform,
    required String callingMethod,
    required String callStatus,
    String? notes,
  }) async {
    final res = await _client
        .post(
          _uri('/call-history'),
          headers: _headers,
          body: jsonEncode({
            if (contactId != null) 'contactId': contactId,
            'contactName': contactName,
            'phoneNumber': phoneNumber,
            'platform': platform,
            'callingMethod': callingMethod,
            'callStatus': callStatus,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
          }),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return CallHistoryEntry.fromJson(data);
  }

  Future<CallHistoryEntry> updateCallStatus(
      int id, String callStatus, String? notes) async {
    final res = await _client
        .patch(
          _uri('/call-history/$id/status'),
          headers: _headers,
          body: jsonEncode({
            'callStatus': callStatus,
            if (notes != null) 'notes': notes,
          }),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return CallHistoryEntry.fromJson(data);
  }

  Future<void> deleteCallHistory(int id) async {
    final res = await _client
        .delete(_uri('/call-history/$id'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    await _handleResponse(res);
  }

  Future<Map<String, String>> fetchSettings() async {
    final res = await _client
        .get(_uri('/settings'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return data.map((k, v) => MapEntry(k, v?.toString() ?? ''));
  }

  Future<Map<String, String>> updateSettings(
      Map<String, String> updates) async {
    final res = await _client
        .put(
          _uri('/settings'),
          headers: _headers,
          body: jsonEncode({'settings': updates}),
        )
        .timeout(const Duration(seconds: 6));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return data.map((k, v) => MapEntry(k, v?.toString() ?? ''));
  }

  Future<Map<String, dynamic>> exportBackup(
      {bool includeCallHistory = true}) async {
    final res = await _client
        .get(
          _uri('/backup/export',
              {'includeCallHistory': '$includeCallHistory'}),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 10));
    return await _handleResponse(res) as Map<String, dynamic>;
  }

  Future<BackupRestoreResult> restoreBackup(
    Map<String, dynamic> payload, {
    bool replaceExisting = false,
  }) async {
    final res = await _client
        .post(
          _uri('/backup/restore', {'replaceExisting': '$replaceExisting'}),
          headers: _headers,
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));
    final data = await _handleResponse(res) as Map<String, dynamic>;
    return BackupRestoreResult.fromJson(data);
  }
}
