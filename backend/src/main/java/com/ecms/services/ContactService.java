package com.ecms.services;

import com.ecms.dto.ContactRequest;
import com.ecms.dto.ContactResponse;
import com.ecms.exception.ResourceNotFoundException;
import com.ecms.models.Contact;
import com.ecms.models.ContactCategory;
import com.ecms.repositories.ContactRepository;
import com.ecms.util.PhoneNumberUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class ContactService {

    private final ContactRepository contactRepository;
    private final CategoryService categoryService;
    private final AuditLogService auditLogService;

    public ContactService(
            ContactRepository contactRepository,
            CategoryService categoryService,
            AuditLogService auditLogService) {
        this.contactRepository = contactRepository;
        this.categoryService = categoryService;
        this.auditLogService = auditLogService;
    }

    @Transactional(readOnly = true)
    public List<ContactResponse> search(String query, Long categoryId) {
        String normalizedQuery = (query == null || query.isBlank()) ? null : query.trim();
        return contactRepository.search(normalizedQuery, categoryId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public ContactResponse findById(Long id) {
        return toResponse(getEntityById(id));
    }

    @Transactional(readOnly = true)
    public Contact getEntityById(Long id) {
        return contactRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Contact not found with id " + id));
    }

    @Transactional
    public ContactResponse create(ContactRequest request) {
        ContactCategory category = categoryService.getEntityById(request.categoryId());
        Contact contact = new Contact();
        applyRequest(contact, request, category);
        Contact saved = contactRepository.save(contact);
        auditLogService.record("CONTACT_CREATED", "CONTACT", String.valueOf(saved.getId()),
                "Added contact: " + saved.getName());
        return toResponse(saved);
    }

    @Transactional
    public ContactResponse update(Long id, ContactRequest request) {
        Contact contact = getEntityById(id);
        ContactCategory category = categoryService.getEntityById(request.categoryId());
        applyRequest(contact, request, category);
        Contact saved = contactRepository.save(contact);
        auditLogService.record("CONTACT_UPDATED", "CONTACT", String.valueOf(saved.getId()),
                "Updated contact: " + saved.getName());
        return toResponse(saved);
    }

    @Transactional
    public void delete(Long id) {
        Contact contact = getEntityById(id);
        String name = contact.getName();
        contactRepository.delete(contact);
        auditLogService.record("CONTACT_DELETED", "CONTACT", String.valueOf(id),
                "Deleted contact: " + name);
    }

    @Transactional(readOnly = true)
    public List<ContactResponse> getRecentlyAdded() {
        return contactRepository.findTop5ByOrderByCreatedAtDesc()
                .stream()
                .map(this::toResponse)
                .toList();
    }

    public ContactResponse toResponse(Contact c) {
        ContactCategory cat = c.getCategory();
        return new ContactResponse(
                c.getId(),
                c.getName(),
                c.getPhoneNumber(),
                c.getAltPhoneNumber(),
                cat.getId(),
                cat.getName(),
                cat.getColorHex(),
                cat.getIconName(),
                c.getRelationship(),
                c.getAddress(),
                c.getDescription(),
                c.isFavorite(),
                c.getCreatedAt(),
                c.getUpdatedAt()
        );
    }

    private void applyRequest(Contact contact, ContactRequest request, ContactCategory category) {
        contact.setName(request.name().trim());
        contact.setPhoneNumber(PhoneNumberUtils.normalizeAndValidate(request.phoneNumber(), "Phone number", true));
        contact.setAltPhoneNumber(PhoneNumberUtils.normalizeAndValidate(request.altPhoneNumber(), "Alternative phone number", false));
        contact.setCategory(category);
        contact.setRelationship(request.relationship().trim());
        contact.setAddress(trimToNull(request.address()));
        contact.setDescription(trimToNull(request.description()));
        contact.setFavorite(Boolean.TRUE.equals(request.favorite()));
    }

    private String trimToNull(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }
}
