package com.ecms.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ContactRequest(
        @NotBlank(message = "Contact name is required")
        @Size(max = 120, message = "Contact name must be at most 120 characters")
        String name,

        @NotBlank(message = "Phone number is required")
        @Size(max = 30, message = "Phone number must be at most 30 characters")
        String phoneNumber,

        @Size(max = 30, message = "Alternative phone number must be at most 30 characters")
        String altPhoneNumber,

        @NotNull(message = "Category ID is required")
        Long categoryId,

        @NotBlank(message = "Relationship is required")
        @Size(max = 80, message = "Relationship must be at most 80 characters")
        String relationship,

        @Size(max = 1000, message = "Address must be at most 1000 characters")
        String address,

        @Size(max = 2000, message = "Description must be at most 2000 characters")
        String description,

        Boolean favorite
) {}
