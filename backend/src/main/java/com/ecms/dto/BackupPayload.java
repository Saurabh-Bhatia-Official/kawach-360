package com.ecms.dto;

import java.time.Instant;
import java.util.List;

public record BackupPayload(
        String schemaVersion,
        Instant exportedAt,
        String databaseMode,
        List<CategoryBackupItem> categories,
        List<ContactBackupItem> contacts,
        List<SettingBackupItem> settings,
        List<CallHistoryBackupItem> callHistory
) {
    public record CategoryBackupItem(String name, String description, String colorHex, String iconName, String conferenceLink, boolean system) {}

    public record ContactBackupItem(
            String name,
            String phoneNumber,
            String altPhoneNumber,
            String categoryName,
            String relationship,
            String address,
            String description,
            boolean favorite
    ) {}

    public record SettingBackupItem(String settingKey, String settingValue, String valueType, String description) {}

    public record CallHistoryBackupItem(
            String contactName,
            String phoneNumber,
            Instant calledAt,
            String platform,
            String callingMethod,
            String callStatus,
            String notes
    ) {}
}
