package com.ecms.dto;

public record BackupRestoreResponse(
        int categoriesRestored,
        int contactsRestored,
        int contactsSkipped,
        int settingsRestored,
        int callHistoryRestored,
        String mode
) {}
