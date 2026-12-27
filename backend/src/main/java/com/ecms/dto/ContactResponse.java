package com.ecms.dto;

import java.time.Instant;

public record ContactResponse(
        Long id,
        String name,
        String phoneNumber,
        String altPhoneNumber,
        Long categoryId,
        String categoryName,
        String categoryColorHex,
        String categoryIconName,
        String relationship,
        String address,
        String description,
        boolean favorite,
        Instant createdAt,
        Instant updatedAt
) {}
