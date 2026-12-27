import 'package:flutter/foundation.dart';

class ContactCategory {
  final int id;
  final String name;
  final String? description;
  final String colorHex;
  final String iconName;
  final String? conferenceLink;
  final bool system;
  final int contactCount;

  const ContactCategory({
    required this.id,
    required this.name,
    this.description,
    this.colorHex = '#1E40AF',
    this.iconName = 'label',
    this.conferenceLink,
    this.system = false,
    this.contactCount = 0,
  });

  factory ContactCategory.fromJson(Map<String, dynamic> json) {
    return ContactCategory(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? 'Other',
      description: json['description'] as String?,
      colorHex: json['colorHex'] as String? ?? '#1E40AF',
      iconName: json['iconName'] as String? ?? 'label',
      conferenceLink: json['conferenceLink'] as String?,
      system: json['system'] as bool? ?? false,
      contactCount: (json['contactCount'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'colorHex': colorHex,
        'iconName': iconName,
        'conferenceLink': conferenceLink,
        'system': system,
      };
}

class Contact {
  final int id;
  final String name;
  final String phoneNumber;
  final String? altPhoneNumber;
  final int categoryId;
  final String categoryName;
  final String categoryColorHex;
  final String categoryIconName;
  final String relationship;
  final String? address;
  final String? description;
  final bool favorite;
  final int priorityOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Contact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.altPhoneNumber,
    required this.categoryId,
    required this.categoryName,
    this.categoryColorHex = '#1E40AF',
    this.categoryIconName = 'label',
    required this.relationship,
    this.address,
    this.description,
    this.favorite = false,
    this.priorityOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      altPhoneNumber: json['altPhoneNumber'] as String?,
      categoryId: (json['categoryId'] as num).toInt(),
      categoryName: json['categoryName'] as String? ?? 'Other',
      categoryColorHex: json['categoryColorHex'] as String? ?? '#1E40AF',
      categoryIconName: json['categoryIconName'] as String? ?? 'label',
      relationship: json['relationship'] as String? ?? '',
      address: json['address'] as String?,
      description: json['description'] as String?,
      favorite: json['favorite'] as bool? ?? false,
      priorityOrder: (json['priorityOrder'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toRequestJson() => {
        'name': name,
        'phoneNumber': phoneNumber,
        'altPhoneNumber': altPhoneNumber,
        'categoryId': categoryId,
        'relationship': relationship,
        'address': address,
        'description': description,
        'favorite': favorite,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'altPhoneNumber': altPhoneNumber,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'categoryColorHex': categoryColorHex,
        'categoryIconName': categoryIconName,
        'relationship': relationship,
        'address': address,
        'description': description,
        'favorite': favorite,
        'priorityOrder': priorityOrder,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
}

class ContactFormInput {
  final String name;
  final String phoneNumber;
  final String? altPhoneNumber;
  final int categoryId;
  final String relationship;
  final String? address;
  final String? description;
  final bool favorite;

  const ContactFormInput({
    required this.name,
    required this.phoneNumber,
    this.altPhoneNumber,
    required this.categoryId,
    required this.relationship,
    this.address,
    this.description,
    this.favorite = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'phoneNumber': phoneNumber.trim(),
        'altPhoneNumber':
            (altPhoneNumber == null || altPhoneNumber!.trim().isEmpty)
                ? null
                : altPhoneNumber!.trim(),
        'categoryId': categoryId,
        'relationship': relationship.trim(),
        'address': (address == null || address!.trim().isEmpty)
            ? null
            : address!.trim(),
        'description': (description == null || description!.trim().isEmpty)
            ? null
            : description!.trim(),
        'favorite': favorite,
      };
}

class CallHistoryEntry {
  final int id;
  final int? contactId;
  final String contactName;
  final String phoneNumber;
  final DateTime calledAt;
  final String platform;
  final String callingMethod;
  final String callStatus;
  final String? notes;

  const CallHistoryEntry({
    required this.id,
    this.contactId,
    required this.contactName,
    required this.phoneNumber,
    required this.calledAt,
    required this.platform,
    required this.callingMethod,
    required this.callStatus,
    this.notes,
  });

  factory CallHistoryEntry.fromJson(Map<String, dynamic> json) {
    return CallHistoryEntry(
      id: (json['id'] as num).toInt(),
      contactId: (json['contactId'] as num?)?.toInt(),
      contactName: json['contactName'] as String? ?? 'Unknown',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      calledAt: DateTime.tryParse(json['calledAt'] as String? ?? '') ??
          DateTime.now(),
      platform: json['platform'] as String? ?? 'UNKNOWN',
      callingMethod: json['callingMethod'] as String? ?? 'TEL_LINK',
      callStatus: json['callStatus'] as String? ?? 'INITIATED',
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactId': contactId,
        'contactName': contactName,
        'phoneNumber': phoneNumber,
        'calledAt': calledAt.toIso8601String(),
        'platform': platform,
        'callingMethod': callingMethod,
        'callStatus': callStatus,
        'notes': notes,
      };
}

class CategorySummaryItem {
  final int categoryId;
  final String categoryName;
  final String colorHex;
  final String iconName;
  final int count;

  const CategorySummaryItem({
    required this.categoryId,
    required this.categoryName,
    required this.colorHex,
    required this.iconName,
    required this.count,
  });

  factory CategorySummaryItem.fromJson(Map<String, dynamic> json) {
    return CategorySummaryItem(
      categoryId: (json['categoryId'] as num).toInt(),
      categoryName: json['categoryName'] as String? ?? 'Other',
      colorHex: json['colorHex'] as String? ?? '#1E40AF',
      iconName: json['iconName'] as String? ?? 'label',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardSummary {
  final int totalContacts;
  final int totalCategories;
  final int totalCalls;
  final List<CategorySummaryItem> categorySummary;
  final List<Contact> recentlyAddedContacts;
  final List<CallHistoryEntry> recentlyCalledContacts;

  const DashboardSummary({
    required this.totalContacts,
    required this.totalCategories,
    required this.totalCalls,
    required this.categorySummary,
    required this.recentlyAddedContacts,
    required this.recentlyCalledContacts,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      totalContacts: (json['totalContacts'] as num?)?.toInt() ?? 0,
      totalCategories: (json['totalCategories'] as num?)?.toInt() ?? 0,
      totalCalls: (json['totalCalls'] as num?)?.toInt() ?? 0,
      categorySummary: (json['categorySummary'] as List<dynamic>? ?? [])
          .map((e) => CategorySummaryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentlyAddedContacts:
          (json['recentlyAddedContacts'] as List<dynamic>? ?? [])
              .map((e) => Contact.fromJson(e as Map<String, dynamic>))
              .toList(),
      recentlyCalledContacts:
          (json['recentlyCalledContacts'] as List<dynamic>? ?? [])
              .map((e) => CallHistoryEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
    );
  }
}

class CallOutcome {
  final int? callHistoryId;
  final String phoneNumber;
  final String contactName;
  final String platform;
  final String callingMethod;
  final String callStatus;
  final String message;
  final String dialUri;

  const CallOutcome({
    this.callHistoryId,
    required this.phoneNumber,
    required this.contactName,
    required this.platform,
    required this.callingMethod,
    required this.callStatus,
    required this.message,
    required this.dialUri,
  });
}

class BackendHealth {
  final bool online;
  final String databaseMode;
  final String version;
  final String message;

  const BackendHealth({
    required this.online,
    required this.databaseMode,
    required this.version,
    required this.message,
  });
}

class BackupRestoreResult {
  final int categoriesRestored;
  final int contactsRestored;
  final int contactsSkipped;
  final int settingsRestored;
  final int callHistoryRestored;
  final String mode;

  const BackupRestoreResult({
    required this.categoriesRestored,
    required this.contactsRestored,
    required this.contactsSkipped,
    required this.settingsRestored,
    required this.callHistoryRestored,
    required this.mode,
  });

  factory BackupRestoreResult.fromJson(Map<String, dynamic> json) {
    return BackupRestoreResult(
      categoriesRestored: (json['categoriesRestored'] as num?)?.toInt() ?? 0,
      contactsRestored: (json['contactsRestored'] as num?)?.toInt() ?? 0,
      contactsSkipped: (json['contactsSkipped'] as num?)?.toInt() ?? 0,
      settingsRestored: (json['settingsRestored'] as num?)?.toInt() ?? 0,
      callHistoryRestored: (json['callHistoryRestored'] as num?)?.toInt() ?? 0,
      mode: json['mode'] as String? ?? 'MERGE',
    );
  }
}

String detectPlatformCode() {
  if (kIsWeb) return 'WEB';
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'ANDROID';
    case TargetPlatform.iOS:
      return 'IOS';
    case TargetPlatform.windows:
      return 'WINDOWS';
    case TargetPlatform.macOS:
      return 'MACOS';
    case TargetPlatform.linux:
      return 'LINUX';
    case TargetPlatform.fuchsia:
      return 'UNKNOWN';
  }
}
