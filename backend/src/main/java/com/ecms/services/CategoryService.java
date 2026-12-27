package com.ecms.services;

import com.ecms.dto.CategoryRequest;
import com.ecms.dto.CategoryResponse;
import com.ecms.exception.BadRequestException;
import com.ecms.exception.ConflictException;
import com.ecms.exception.ResourceNotFoundException;
import com.ecms.models.ContactCategory;
import com.ecms.repositories.ContactCategoryRepository;
import com.ecms.repositories.ContactRepository;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class CategoryService {

    private final ContactCategoryRepository categoryRepository;
    private final ContactRepository contactRepository;
    private final AuditLogService auditLogService;

    public CategoryService(
            ContactCategoryRepository categoryRepository,
            ContactRepository contactRepository,
            AuditLogService auditLogService) {
        this.categoryRepository = categoryRepository;
        this.contactRepository = contactRepository;
        this.auditLogService = auditLogService;
    }

    @Transactional(readOnly = true)
    public List<CategoryResponse> findAll() {
        return categoryRepository.findAll(Sort.by(Sort.Direction.ASC, "name"))
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public ContactCategory getEntityById(Long id) {
        return categoryRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Category not found with id " + id));
    }

    @Transactional
    public CategoryResponse create(CategoryRequest request) {
        String name = request.name().trim();
        if (categoryRepository.existsByNameIgnoreCase(name)) {
            throw new ConflictException("Category already exists: " + name);
        }
        ContactCategory category = new ContactCategory();
        category.setName(name);
        category.setDescription(trimToNull(request.description()));
        category.setColorHex(request.colorHex() != null ? request.colorHex() : "#1E40AF");
        category.setIconName(request.iconName() != null && !request.iconName().isBlank() ? request.iconName().trim() : "label");
        category.setConferenceLink(validateConferenceLink(request.conferenceLink()));
        category.setSystem(false);

        ContactCategory saved = categoryRepository.save(category);
        auditLogService.record("CATEGORY_CREATED", "CATEGORY", String.valueOf(saved.getId()), "Created category: " + saved.getName());
        return toResponse(saved);
    }

    @Transactional
    public CategoryResponse update(Long id, CategoryRequest request) {
        ContactCategory category = getEntityById(id);
        String name = request.name().trim();
        if (!category.getName().equalsIgnoreCase(name) && categoryRepository.existsByNameIgnoreCase(name)) {
            throw new ConflictException("Category already exists: " + name);
        }
        category.setName(name);
        category.setDescription(trimToNull(request.description()));
        if (request.colorHex() != null) category.setColorHex(request.colorHex());
        if (request.iconName() != null && !request.iconName().isBlank()) category.setIconName(request.iconName().trim());
        category.setConferenceLink(validateConferenceLink(request.conferenceLink()));

        ContactCategory saved = categoryRepository.save(category);
        auditLogService.record("CATEGORY_UPDATED", "CATEGORY", String.valueOf(saved.getId()), "Updated category: " + saved.getName());
        return toResponse(saved);
    }

    @Transactional
    public void delete(Long id) {
        ContactCategory category = getEntityById(id);
        if (category.isSystem()) {
            throw new ConflictException("Default system categories cannot be deleted.");
        }
        long count = contactRepository.countByCategoryId(id);
        if (count > 0) {
            throw new ConflictException("Cannot delete category while " + count + " contact(s) are assigned to it.");
        }
        categoryRepository.delete(category);
        auditLogService.record("CATEGORY_DELETED", "CATEGORY", String.valueOf(id), "Deleted category: " + category.getName());
    }

    private CategoryResponse toResponse(ContactCategory c) {
        long count = contactRepository.countByCategoryId(c.getId());
        return new CategoryResponse(
                c.getId(), c.getName(), c.getDescription(), c.getColorHex(), c.getIconName(),
                c.getConferenceLink(), c.isSystem(), count, c.getCreatedAt(), c.getUpdatedAt()
        );
    }

    private String validateConferenceLink(String raw) {
        String trimmed = trimToNull(raw);
        if (trimmed == null) return null;
        String lower = trimmed.toLowerCase();
        if (lower.startsWith("https://")
                || lower.startsWith("http://")
                || lower.startsWith("sip:")
                || lower.startsWith("sips:")
                || lower.startsWith("tel:")) {
            return trimmed;
        }
        throw new BadRequestException(
                "Conference link must start with https://, http://, sip:, sips:, or tel:.");
    }

    private String trimToNull(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }
}
