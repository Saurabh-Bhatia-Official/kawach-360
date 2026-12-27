package com.ecms.config;

import com.ecms.models.AppSetting;
import com.ecms.models.ContactCategory;
import com.ecms.repositories.AppSettingRepository;
import com.ecms.repositories.ContactCategoryRepository;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

/**
 * Ensures default categories and settings exist on fresh databases (e.g., SQLite or test H2).
 * Never pre-populates phone numbers or auto-calls any number.
 */
@Component
public class DataSeeder implements ApplicationRunner {

    private final ContactCategoryRepository categoryRepository;
    private final AppSettingRepository settingRepository;

    public DataSeeder(ContactCategoryRepository categoryRepository, AppSettingRepository settingRepository) {
        this.categoryRepository = categoryRepository;
        this.settingRepository = settingRepository;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        if (categoryRepository.count() == 0) {
            List<String[]> defaults = List.of(
                    new String[]{"Family", "Immediate and extended family members", "#0F766E", "family_restroom"},
                    new String[]{"Medical", "Doctors, hospitals, clinics, and ambulance services", "#DC2626", "local_hospital"},
                    new String[]{"Police & Security", "Local police stations and security contacts", "#1D4ED8", "shield"},
                    new String[]{"Fire & Rescue", "Fire department and rescue services", "#EA580C", "local_fire_department"},
                    new String[]{"Workplace", "Office security, HR, and colleagues", "#4338CA", "business"},
                    new String[]{"Neighbors", "Trusted nearby residents and building managers", "#0369A1", "home"},
                    new String[]{"Utilities", "Electricity, gas, water, and roadside assistance", "#CA8A04", "build"},
                    new String[]{"Other", "Personal or miscellaneous emergency contacts", "#475569", "label"}
            );
            for (String[] item : defaults) {
                ContactCategory c = new ContactCategory();
                c.setName(item[0]);
                c.setDescription(item[1]);
                c.setColorHex(item[2]);
                c.setIconName(item[3]);
                c.setSystem(true);
                categoryRepository.save(c);
            }
        }

        seedSetting("app.name", "Kawach 360", "STRING", "Application display name");
        seedSetting("app.version", "1.0.0", "STRING", "Application version");
        seedSetting("calling.mobile_method", "NATIVE_DIALER", "STRING", "Calling method on Android and iOS");
        seedSetting("calling.desktop_method", "TEL_LINK", "STRING", "Calling method on Windows, macOS, and Linux");
        seedSetting("calling.web_method", "TEL_LINK", "STRING", "Calling method on web browsers");
        seedSetting("calling.sip_prefix", "sip:", "STRING", "URI prefix used when SIP_URI is selected");
        seedSetting("calling.confirm_before_call", "true", "BOOLEAN", "Confirm before initiating an individual call");
        seedSetting("security.login_enabled", "false", "BOOLEAN", "Enable optional local passcode/login gate");
        seedSetting("ui.default_theme", "light", "STRING", "Preferred UI theme (light, dark, system)");
        seedSetting("ui.compact_cards", "false", "BOOLEAN", "Use compact contact card layout");
        seedSetting("backup.include_call_history", "true", "BOOLEAN", "Include call history in backup exports");
    }

    private void seedSetting(String key, String value, String type, String description) {
        if (!settingRepository.existsById(key)) {
            settingRepository.save(new AppSetting(key, value, type, description));
        }
    }
}
