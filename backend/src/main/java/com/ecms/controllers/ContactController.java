package com.ecms.controllers;

import com.ecms.dto.*;
import com.ecms.services.CallHistoryService;
import com.ecms.services.ContactService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/v1/contacts")
public class ContactController {

    private final ContactService contactService;
    private final CallHistoryService callHistoryService;

    public ContactController(ContactService contactService, CallHistoryService callHistoryService) {
        this.contactService = contactService;
        this.callHistoryService = callHistoryService;
    }

    @GetMapping
    public List<ContactResponse> list(
            @RequestParam(required = false) String query,
            @RequestParam(required = false) Long categoryId) {
        return contactService.search(query, categoryId);
    }

    @GetMapping("/{id}")
    public ContactResponse getById(@PathVariable Long id) {
        return contactService.findById(id);
    }

    @PostMapping
    public ResponseEntity<ContactResponse> create(@Valid @RequestBody ContactRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(contactService.create(request));
    }

    @PutMapping("/{id}")
    public ContactResponse update(@PathVariable Long id, @Valid @RequestBody ContactRequest request) {
        return contactService.update(id, request);
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        contactService.delete(id);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/{id}/call-history")
    public List<CallHistoryResponse> getContactCallHistory(@PathVariable Long id) {
        contactService.findById(id); // validate existence
        return callHistoryService.findByContact(id);
    }

    /**
     * Initiates a single, user-confirmed call for ONE contact.
     * Bulk or automatic calling of multiple contacts is intentionally not provided.
     */
    @PostMapping("/{id}/call")
    public InitiateCallResponse initiateCall(
            @PathVariable Long id,
            @Valid @RequestBody InitiateCallRequest request) {
        return callHistoryService.initiateSingleCall(id, request);
    }
}
