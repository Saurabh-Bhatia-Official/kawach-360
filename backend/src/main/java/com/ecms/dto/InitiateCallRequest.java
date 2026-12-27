package com.ecms.dto;

import com.ecms.models.CallPlatform;
import com.ecms.models.CallingMethod;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record InitiateCallRequest(
        @NotNull(message = "Platform is required")
        CallPlatform platform,

        CallingMethod preferredMethod,

        boolean useAlternativeNumber,

        @Size(max = 500)
        String notes
) {}
