package com.ecms.controllers;

import com.ecms.dto.SettingsUpdateRequest;
import com.ecms.models.AppSetting;
import com.ecms.services.SettingsService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/v1/settings")
public class SettingsController {

    private final SettingsService settingsService;

    public SettingsController(SettingsService settingsService) {
        this.settingsService = settingsService;
    }

    @GetMapping
    public Map<String, String> getAllAsMap() {
        return settingsService.getAllAsMap();
    }

    @GetMapping("/detailed")
    public List<AppSetting> getDetailed() {
        return settingsService.getAll();
    }

    @PutMapping
    public Map<String, String> update(@Valid @RequestBody SettingsUpdateRequest request) {
        return settingsService.updateSettings(request.settings());
    }
}
