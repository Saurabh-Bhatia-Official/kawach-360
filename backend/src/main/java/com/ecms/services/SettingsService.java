package com.ecms.services;

import com.ecms.models.AppSetting;
import com.ecms.repositories.AppSettingRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class SettingsService {

    private final AppSettingRepository settingRepository;
    private final AuditLogService auditLogService;

    public SettingsService(AppSettingRepository settingRepository, AuditLogService auditLogService) {
        this.settingRepository = settingRepository;
        this.auditLogService = auditLogService;
    }

    @Transactional(readOnly = true)
    public List<AppSetting> getAll() {
        return settingRepository.findAllByOrderBySettingKeyAsc();
    }

    @Transactional(readOnly = true)
    public Map<String, String> getAllAsMap() {
        Map<String, String> map = new LinkedHashMap<>();
        for (AppSetting s : settingRepository.findAllByOrderBySettingKeyAsc()) {
            map.put(s.getSettingKey(), s.getSettingValue());
        }
        return map;
    }

    @Transactional(readOnly = true)
    public String getValueOrDefault(String key, String defaultValue) {
        return settingRepository.findById(key)
                .map(AppSetting::getSettingValue)
                .orElse(defaultValue);
    }

    @Transactional
    public Map<String, String> updateSettings(Map<String, String> updates) {
        for (Map.Entry<String, String> entry : updates.entrySet()) {
            String key = entry.getKey() == null ? "" : entry.getKey().trim();
            if (key.isEmpty()) continue;
            String value = entry.getValue() == null ? "" : entry.getValue().trim();
            AppSetting setting = settingRepository.findById(key)
                    .orElseGet(() -> new AppSetting(key, value, "STRING", "User preference"));
            setting.setSettingValue(value);
            settingRepository.save(setting);
        }
        auditLogService.record("SETTINGS_UPDATED", "SETTINGS", "app_settings",
                "Updated " + updates.size() + " setting(s)");
        return getAllAsMap();
    }
}
