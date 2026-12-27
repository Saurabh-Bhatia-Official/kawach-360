package com.ecms.dto;

import com.ecms.models.CallPlatform;
import com.ecms.models.CallStatus;
import com.ecms.models.CallingMethod;
import java.time.Instant;

public record CallHistoryResponse(
        Long id,
        Long contactId,
        String contactName,
        String phoneNumber,
        Instant calledAt,
        CallPlatform platform,
        CallingMethod callingMethod,
        CallStatus callStatus,
        String notes,
        Instant createdAt
) {}
