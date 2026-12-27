package com.ecms.controllers;

import com.ecms.dto.BackupPayload;
import com.ecms.dto.BackupRestoreResponse;
import com.ecms.services.BackupService;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/backup")
public class BackupController {

    private final BackupService backupService;

    public BackupController(BackupService backupService) {
        this.backupService = backupService;
    }

    @GetMapping("/export")
    public BackupPayload exportBackup(
            @RequestParam(defaultValue = "true") boolean includeCallHistory) {
        return backupService.exportBackup(includeCallHistory);
    }

    @PostMapping("/restore")
    public BackupRestoreResponse restoreBackup(
            @RequestBody BackupPayload payload,
            @RequestParam(defaultValue = "false") boolean replaceExisting) {
        return backupService.restoreBackup(payload, replaceExisting);
    }
}
