package com.ecms.dto;

import jakarta.validation.constraints.NotNull;
import java.util.Map;

public record SettingsUpdateRequest(
        @NotNull(message = "Settings map is required")
        Map<String, String> settings
) {}
