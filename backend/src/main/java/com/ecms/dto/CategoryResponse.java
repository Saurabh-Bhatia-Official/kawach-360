package com.ecms.dto;

import java.time.Instant;

public record CategoryResponse(
        Long id,
        String name,
        String description,
        String colorHex,
        String iconName,
        String conferenceLink,
        boolean system,
        long contactCount,
        Instant createdAt,
        Instant updatedAt
) {}
