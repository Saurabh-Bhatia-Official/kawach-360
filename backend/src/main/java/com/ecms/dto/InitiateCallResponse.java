package com.ecms.dto;

import com.ecms.models.CallPlatform;
import com.ecms.models.CallStatus;
import com.ecms.models.CallingMethod;

public record InitiateCallResponse(
        Long callHistoryId,
        Long contactId,
        String contactName,
        String phoneNumber,
        CallPlatform platform,
        CallingMethod callingMethod,
        String dialUri,
        CallStatus initialStatus,
        String message
) {}
