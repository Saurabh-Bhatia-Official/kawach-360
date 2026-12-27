package com.ecms.util;

import com.ecms.exception.BadRequestException;
import java.util.regex.Pattern;

public final class PhoneNumberUtils {

    // Permits optional leading +, digits, spaces, hyphens, parentheses
    private static final Pattern ALLOWED_CHARS = Pattern.compile("^[+]?[0-9(][0-9\\s().-]{1,28}$");
    private static final Pattern NON_DIAL_CHARS = Pattern.compile("[^0-9+*#]");

    private PhoneNumberUtils() {}

    public static String normalizeAndValidate(String raw, String fieldName, boolean required) {
        if (raw == null || raw.isBlank()) {
            if (required) {
                throw new BadRequestException(fieldName + " is required.");
            }
            return null;
        }
        String trimmed = raw.trim();
        if (!ALLOWED_CHARS.matcher(trimmed).matches()) {
            throw new BadRequestException(fieldName + " contains invalid characters. Use digits, +, spaces, hyphens, or parentheses.");
        }
        String digitsOnly = trimmed.replaceAll("[^0-9]", "");
        if (digitsOnly.length() < 3 || digitsOnly.length() > 15) {
            throw new BadRequestException(fieldName + " must contain between 3 and 15 digits.");
        }
        return trimmed;
    }

    public static String toDialable(String phoneNumber) {
        if (phoneNumber == null) return "";
        String cleaned = NON_DIAL_CHARS.matcher(phoneNumber.trim()).replaceAll("");
        if (cleaned.startsWith("+")) {
            return "+" + cleaned.substring(1).replace("+", "");
        }
        return cleaned.replace("+", "");
    }
}
