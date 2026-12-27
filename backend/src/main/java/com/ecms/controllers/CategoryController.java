package com.ecms.controllers;

import com.ecms.dto.CategoryRequest;
import com.ecms.dto.CategoryResponse;
import com.ecms.dto.ContactResponse;
import com.ecms.services.CategoryService;
import com.ecms.services.ContactService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/v1/categories")
public class CategoryController {

    private final CategoryService categoryService;
    private final ContactService contactService;

    public CategoryController(CategoryService categoryService, ContactService contactService) {
        this.categoryService = categoryService;
        this.contactService = contactService;
    }

    @GetMapping
    public List<CategoryResponse> list() {
        return categoryService.findAll();
    }

    /**
     * Returns contacts belonging to a category ordered favorites-first
     * for assisted, step-by-step emergency group calling.
     * Each call must still be initiated individually by the user.
     */
    @GetMapping("/{id}/contacts")
    public List<ContactResponse> listContacts(@PathVariable Long id) {
        categoryService.getEntityById(id); // validate category exists
        return contactService.search(null, id);
    }

    @PostMapping
    public ResponseEntity<CategoryResponse> create(@Valid @RequestBody CategoryRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(categoryService.create(request));
    }

    @PutMapping("/{id}")
    public CategoryResponse update(@PathVariable Long id, @Valid @RequestBody CategoryRequest request) {
        return categoryService.update(id, request);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        categoryService.delete(id);
        return ResponseEntity.noContent().build();
    }
}
