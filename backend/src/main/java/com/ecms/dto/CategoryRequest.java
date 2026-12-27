package com.ecms.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record CategoryRequest(
        @NotBlank(message = "Category name is required")
        @Size(max = 80, message = "Category name must be at most 80 characters")
        String name,

        @Size(max = 500, message = "Description must be at most 500 characters")
        String description,

        @Pattern(regexp = "^#[0-9A-Fa-f]{6}$", message = "Color must be a hex code like #1E40AF")
        String colorHex,

        @Size(max = 40, message = "Icon name must be at most 40 characters")
        String iconName,

        @Size(max = 500, message = "Conference link must be at most 500 characters")
        String conferenceLink
) {}
