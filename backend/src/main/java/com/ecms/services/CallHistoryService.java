package com.ecms.services;

import com.ecms.dto.CallHistoryRequest;
import com.ecms.dto.CallHistoryResponse;
import com.ecms.dto.InitiateCallRequest;
import com.ecms.dto.InitiateCallResponse;
import com.ecms.exception.BadRequestException;
import com.ecms.exception.ResourceNotFoundException;
import com.ecms.models.*;
import com.ecms.repositories.CallHistoryRepository;
import com.ecms.util.PhoneNumberUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.Instant;
import java.util.List;

@Service
public class CallHistoryService {

    private final CallHistoryRepository callHistoryRepository;
    private final ContactService contactService;
    private final SettingsService settingsService;
    private final AuditLogService auditLogService;

    public CallHistoryService(
            CallHistoryRepository callHistoryRepository,
            ContactService contactService,
            SettingsService settingsService,
            AuditLogService auditLogService) {
        this.callHistoryRepository = callHistoryRepository;
        this.contactService = contactService;
        this.settingsService = settingsService;
        this.auditLogService = auditLogService;
    }

    @Transactional(readOnly = true)
    public List<CallHistoryResponse> findAll(String query) {
        String normalized = (query == null || query.isBlank()) ? null : query.trim();
        return callHistoryRepository.search(normalized)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<CallHistoryResponse> findByContact(Long contactId) {
        return callHistoryRepository.findByContactIdOrderByCalledAtDesc(contactId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<CallHistoryResponse> getRecentlyCalled() {
        return callHistoryRepository.findTop5ByOrderByCalledAtDesc()
                .stream()
                .map(this::toResponse)
                .toList();
    }

    /**
     * Initiates a single, user-triggered call for ONE contact.
     * Bulk or automatic calling is intentionally unsupported by design.
     */
    @Transactional
    public InitiateCallResponse initiateSingleCall(Long contactId, InitiateCallRequest request) {
        Contact contact = contactService.getEntityById(contactId);
        String numberToCall = request.useAlternativeNumber() ? contact.getAltPhoneNumber() : contact.getPhoneNumber();
        if (numberToCall == null || numberToCall.isBlank()) {
            throw new BadRequestException("Selected phone number is not available for this contact.");
        }

        CallingMethod method = resolveCallingMethod(request.platform(), request.preferredMethod());
        String dialable = PhoneNumberUtils.toDialable(numberToCall);
        String dialUri = buildDialUri(method, dialable);

        CallHistory history = new CallHistory();
        history.setContact(contact);
        history.setContactNameSnapshot(contact.getName());
        history.setPhoneNumber(numberToCall);
        history.setCalledAt(Instant.now());
        history.setPlatform(request.platform());
        history.setCallingMethod(method);
        history.setCallStatus(CallStatus.INITIATED);
        history.setNotes(request.notes() == null || request.notes().isBlank() ? null : request.notes().trim());

        CallHistory saved = callHistoryRepository.save(history);
        auditLogService.record("CALL_INITIATED", "CALL_HISTORY", String.valueOf(saved.getId()),
                "Individual call initiated to " + contact.getName() + " via " + method);

        String message = switch (method) {
            case NATIVE_DIALER -> "Opening native device dialer for individual call.";
            case TEL_LINK -> "Handing off telephone link to your device or browser handler.";
            case SIP_URI -> "Opening SIP/VoIP URI with your configured VoIP client.";
            case VOIP_APP -> "Ready to launch configured desktop VoIP application.";
            case MANUAL_COPY -> "No calling handler configured; dial manually using the number shown.";
        };

        return new InitiateCallResponse(
                saved.getId(),
                contact.getId(),
                contact.getName(),
                numberToCall,
                request.platform(),
                method,
                dialUri,
                saved.getCallStatus(),
                message
        );
    }

    @Transactional
    public CallHistoryResponse recordManual(CallHistoryRequest request) {
        Contact contact = request.contactId() != null ? contactService.getEntityById(request.contactId()) : null;
        String validatedPhone = PhoneNumberUtils.normalizeAndValidate(request.phoneNumber(), "Phone number", true);

        CallHistory history = new CallHistory();
        history.setContact(contact);
        history.setContactNameSnapshot(request.contactName().trim());
        history.setPhoneNumber(validatedPhone);
        history.setCalledAt(Instant.now());
        history.setPlatform(request.platform());
        history.setCallingMethod(request.callingMethod());
        history.setCallStatus(request.callStatus());
        history.setNotes(request.notes() == null || request.notes().isBlank() ? null : request.notes().trim());

        CallHistory saved = callHistoryRepository.save(history);
        auditLogService.record("CALL_RECORDED", "CALL_HISTORY", String.valueOf(saved.getId()),
                "Recorded call attempt to " + saved.getContactNameSnapshot() + " (" + saved.getCallStatus() + ")");
        return toResponse(saved);
    }

    @Transactional
    public CallHistoryResponse updateStatus(Long id, CallStatus status, String notes) {
        CallHistory history = callHistoryRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Call history record not found with id " + id));
        history.setCallStatus(status);
        if (notes != null && !notes.isBlank()) {
            history.setNotes(notes.trim());
        }
        CallHistory saved = callHistoryRepository.save(history);
        return toResponse(saved);
    }

    @Transactional
    public void delete(Long id) {
        CallHistory history = callHistoryRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Call history record not found with id " + id));
        callHistoryRepository.delete(history);
        auditLogService.record("CALL_HISTORY_DELETED", "CALL_HISTORY", String.valueOf(id), "Deleted call history entry");
    }

    private CallingMethod resolveCallingMethod(CallPlatform platform, CallingMethod preferred) {
        if (preferred != null) return preferred;
        String key = switch (platform) {
            case ANDROID, IOS -> "calling.mobile_method";
            case WINDOWS, MACOS, LINUX -> "calling.desktop_method";
            case WEB, UNKNOWN -> "calling.web_method";
        };
        String configured = settingsService.getValueOrDefault(key,
                (platform == CallPlatform.ANDROID || platform == CallPlatform.IOS) ? "NATIVE_DIALER" : "TEL_LINK");
        try {
            return CallingMethod.valueOf(configured.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            return (platform == CallPlatform.ANDROID || platform == CallPlatform.IOS)
                    ? CallingMethod.NATIVE_DIALER
                    : CallingMethod.TEL_LINK;
        }
    }

    private String buildDialUri(CallingMethod method, String dialable) {
        return switch (method) {
            case NATIVE_DIALER, TEL_LINK, VOIP_APP -> "tel:" + dialable;
            case SIP_URI -> {
                String prefix = settingsService.getValueOrDefault("calling.sip_prefix", "sip:");
                if (!prefix.endsWith(":") && !prefix.endsWith("/")) {
                    prefix = prefix + ":";
                }
                yield prefix + dialable;
            }
            case MANUAL_COPY -> dialable;
        };
    }

    public CallHistoryResponse toResponse(CallHistory h) {
        return new CallHistoryResponse(
                h.getId(),
                h.getContact() != null ? h.getContact().getId() : null,
                h.getContactNameSnapshot(),
                h.getPhoneNumber(),
                h.getCalledAt(),
                h.getPlatform(),
                h.getCallingMethod(),
                h.getCallStatus(),
                h.getNotes(),
                h.getCreatedAt()
        );
    }
}
