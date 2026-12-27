package com.ecms.controllers;

import com.ecms.dto.CallHistoryRequest;
import com.ecms.dto.CallHistoryResponse;
import com.ecms.models.CallStatus;
import com.ecms.services.CallHistoryService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/v1/call-history")
public class CallHistoryController {

    private final CallHistoryService callHistoryService;

    public CallHistoryController(CallHistoryService callHistoryService) {
        this.callHistoryService = callHistoryService;
    }

    @GetMapping
    public List<CallHistoryResponse> list(@RequestParam(required = false) String query) {
        return callHistoryService.findAll(query);
    }

    @PostMapping
    public ResponseEntity<CallHistoryResponse> record(@Valid @RequestBody CallHistoryRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(callHistoryService.recordManual(request));
    }

    @PatchMapping("/{id}/status")
    public CallHistoryResponse updateStatus(
            @PathVariable Long id,
            @Valid @RequestBody StatusUpdateRequest request) {
        return callHistoryService.updateStatus(id, request.callStatus(), request.notes());
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        callHistoryService.delete(id);
        return ResponseEntity.noContent().build();
    }

    public record StatusUpdateRequest(@NotNull CallStatus callStatus, String notes) {}
}
