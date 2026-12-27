package com.ecms.dto;

import com.ecms.models.CallPlatform;
import com.ecms.models.CallStatus;
import com.ecms.models.CallingMethod;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record CallHistoryRequest(
        Long contactId,

        @NotBlank(message = "Contact name is required")
        @Size(max = 120)
        String contactName,

        @NotBlank(message = "Phone number is required")
        @Size(max = 30)
        String phoneNumber,

        @NotNull(message = "Platform is required")
        CallPlatform platform,

        @NotNull(message = "Calling method is required")
        CallingMethod callingMethod,

        @NotNull(message = "Call status is required")
        CallStatus callStatus,

        @Size(max = 1000)
        String notes
) {}
