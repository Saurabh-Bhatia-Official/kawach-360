package com.ecms.services;

import com.ecms.dto.BackupPayload;
import com.ecms.dto.BackupRestoreResponse;
import com.ecms.exception.BadRequestException;
import com.ecms.models.*;
import com.ecms.repositories.AppSettingRepository;
import com.ecms.repositories.CallHistoryRepository;
import com.ecms.repositories.ContactCategoryRepository;
import com.ecms.repositories.ContactRepository;
import com.ecms.util.PhoneNumberUtils;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.Instant;
import java.util.List;

@Service
public class BackupService {

    private final ContactCategoryRepository categoryRepository;
    private final ContactRepository contactRepository;
    private final CallHistoryRepository callHistoryRepository;
    private final AppSettingRepository settingRepository;
    private final AuditLogService auditLogService;
    private final String databaseMode;

    public BackupService(
            ContactCategoryRepository categoryRepository,
            ContactRepository contactRepository,
            CallHistoryRepository callHistoryRepository,
            AppSettingRepository settingRepository,
            AuditLogService auditLogService,
            @Value("${ecms.database.mode:postgres}") String databaseMode) {
        this.categoryRepository = categoryRepository;
        this.contactRepository = contactRepository;
        this.callHistoryRepository = callHistoryRepository;
        this.settingRepository = settingRepository;
        this.auditLogService = auditLogService;
        this.databaseMode = databaseMode;
    }

    @Transactional(readOnly = true)
    public BackupPayload exportBackup(boolean includeCallHistory) {
        List<BackupPayload.CategoryBackupItem> categories = categoryRepository.findAll().stream()
                .map(c -> new BackupPayload.CategoryBackupItem(
                        c.getName(), c.getDescription(), c.getColorHex(), c.getIconName(), c.getConferenceLink(), c.isSystem()))
                .toList();

        List<BackupPayload.ContactBackupItem> contacts = contactRepository.findAll().stream()
                .map(c -> new BackupPayload.ContactBackupItem(
                        c.getName(), c.getPhoneNumber(), c.getAltPhoneNumber(),
                        c.getCategory().getName(), c.getRelationship(),
                        c.getAddress(), c.getDescription(), c.isFavorite()))
                .toList();

        List<BackupPayload.SettingBackupItem> settings = settingRepository.findAll().stream()
                .map(s -> new BackupPayload.SettingBackupItem(
                        s.getSettingKey(), s.getSettingValue(), s.getValueType(), s.getDescription()))
                .toList();

        List<BackupPayload.CallHistoryBackupItem> history = includeCallHistory
                ? callHistoryRepository.findAllByOrderByCalledAtDesc().stream()
                        .map(h -> new BackupPayload.CallHistoryBackupItem(
                                h.getContactNameSnapshot(), h.getPhoneNumber(), h.getCalledAt(),
                                h.getPlatform().name(), h.getCallingMethod().name(),
                                h.getCallStatus().name(), h.getNotes()))
                        .toList()
                : List.of();

        auditLogService.record("BACKUP_EXPORTED", "SYSTEM", "backup",
                "Exported " + contacts.size() + " contact(s), includeCallHistory=" + includeCallHistory);

        return new BackupPayload("1.0", Instant.now(), databaseMode, categories, contacts, settings, history);
    }

    @Transactional
    public BackupRestoreResponse restoreBackup(BackupPayload payload, boolean replaceExisting) {
        if (payload == null) {
            throw new BadRequestException("Backup payload is required.");
        }

        if (replaceExisting) {
            callHistoryRepository.deleteAll();
            contactRepository.deleteAll();
        }

        int categoriesRestored = 0;
        if (payload.categories() != null) {
            for (var item : payload.categories()) {
                if (item.name() == null || item.name().isBlank()) continue;
                String name = item.name().trim();
                ContactCategory category = categoryRepository.findByNameIgnoreCase(name)
                        .orElseGet(ContactCategory::new);
                if (category.getId() == null) {
                    category.setName(name);
                    category.setDescription(item.description());
                    category.setColorHex(item.colorHex() != null ? item.colorHex() : "#1E40AF");
                    category.setIconName(item.iconName() != null ? item.iconName() : "label");
                    category.setConferenceLink(item.conferenceLink());
                    category.setSystem(item.system());
                    categoryRepository.save(category);
                    categoriesRestored++;
                }
            }
        }

        ContactCategory fallbackCategory = categoryRepository.findByNameIgnoreCase("Other")
                .orElseGet(() -> categoryRepository.findAll().stream().findFirst()
                        .orElseGet(() -> {
                            ContactCategory c = new ContactCategory();
                            c.setName("Other");
                            c.setDescription("General contacts");
                            c.setColorHex("#475569");
                            c.setIconName("label");
                            c.setSystem(true);
                            return categoryRepository.save(c);
                        }));

        int contactsRestored = 0;
        int contactsSkipped = 0;
        if (payload.contacts() != null) {
            for (var item : payload.contacts()) {
                if (item.name() == null || item.name().isBlank()) {
                    contactsSkipped++;
                    continue;
                }
                String phone = PhoneNumberUtils.normalizeAndValidate(item.phoneNumber(), "Phone number", true);
                if (!replaceExisting && contactRepository.existsByNameIgnoreCaseAndPhoneNumber(item.name().trim(), phone)) {
                    contactsSkipped++;
                    continue;
                }
                ContactCategory category = (item.categoryName() != null && !item.categoryName().isBlank())
                        ? categoryRepository.findByNameIgnoreCase(item.categoryName().trim()).orElse(fallbackCategory)
                        : fallbackCategory;
                Contact contact = new Contact();
                contact.setName(item.name().trim());
                contact.setPhoneNumber(phone);
                contact.setAltPhoneNumber(PhoneNumberUtils.normalizeAndValidate(item.altPhoneNumber(), "Alternative phone number", false));
                contact.setCategory(category);
                contact.setRelationship(item.relationship() == null || item.relationship().isBlank() ? "Contact" : item.relationship().trim());
                contact.setAddress(item.address());
                contact.setDescription(item.description());
                contact.setFavorite(item.favorite());
                contactRepository.save(contact);
                contactsRestored++;
            }
        }

        int settingsRestored = 0;
        if (payload.settings() != null) {
            for (var item : payload.settings()) {
                if (item.settingKey() == null || item.settingKey().isBlank()) continue;
                AppSetting setting = settingRepository.findById(item.settingKey().trim())
                        .orElseGet(() -> new AppSetting(
                                item.settingKey().trim(),
                                item.settingValue() == null ? "" : item.settingValue(),
                                item.valueType() == null ? "STRING" : item.valueType(),
                                item.description()
                        ));
                setting.setSettingValue(item.settingValue() == null ? "" : item.settingValue());
                settingRepository.save(setting);
                settingsRestored++;
            }
        }

        int callHistoryRestored = 0;
        if (payload.callHistory() != null) {
            for (var item : payload.callHistory()) {
                if (item.phoneNumber() == null || item.phoneNumber().isBlank()) continue;
                CallHistory history = new CallHistory();
                history.setContactNameSnapshot(item.contactName() == null ? "Unknown" : item.contactName().trim());
                history.setPhoneNumber(item.phoneNumber().trim());
                history.setCalledAt(item.calledAt() != null ? item.calledAt() : Instant.now());
                history.setPlatform(parseEnum(CallPlatform.class, item.platform(), CallPlatform.UNKNOWN));
                history.setCallingMethod(parseEnum(CallingMethod.class, item.callingMethod(), CallingMethod.TEL_LINK));
                history.setCallStatus(parseEnum(CallStatus.class, item.callStatus(), CallStatus.INITIATED));
                history.setNotes(item.notes());
                callHistoryRepository.save(history);
                callHistoryRestored++;
            }
        }

        String mode = replaceExisting ? "REPLACE" : "MERGE";
        auditLogService.record("BACKUP_RESTORED", "SYSTEM", "backup",
                "Restored backup (" + mode + "): contacts=" + contactsRestored + ", skipped=" + contactsSkipped);

        return new BackupRestoreResponse(
                categoriesRestored, contactsRestored, contactsSkipped, settingsRestored, callHistoryRestored, mode);
    }

    private <E extends Enum<E>> E parseEnum(Class<E> type, String value, E fallback) {
        if (value == null || value.isBlank()) return fallback;
        try {
            return Enum.valueOf(type, value.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            return fallback;
        }
    }
}
