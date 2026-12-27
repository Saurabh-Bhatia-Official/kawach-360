package com.ecms;

import com.ecms.exception.BadRequestException;
import com.ecms.util.PhoneNumberUtils;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

class PhoneNumberUtilsTest {

    @Test
    void acceptsValidPhoneFormats() {
        assertEquals("+91 98765 43210",
                PhoneNumberUtils.normalizeAndValidate("  +91 98765 43210  ", "Phone", true));
        assertEquals("(555) 234-5678",
                PhoneNumberUtils.normalizeAndValidate("(555) 234-5678", "Phone", true));
        assertEquals("100",
                PhoneNumberUtils.normalizeAndValidate("100", "Phone", true));
    }

    @Test
    void allowsOptionalBlankAlternativePhone() {
        assertNull(PhoneNumberUtils.normalizeAndValidate("   ", "Alt phone", false));
        assertNull(PhoneNumberUtils.normalizeAndValidate(null, "Alt phone", false));
    }

    @Test
    void rejectsInvalidPhoneFormats() {
        assertThrows(BadRequestException.class,
                () -> PhoneNumberUtils.normalizeAndValidate("", "Phone", true));
        assertThrows(BadRequestException.class,
                () -> PhoneNumberUtils.normalizeAndValidate("12", "Phone", true));
        assertThrows(BadRequestException.class,
                () -> PhoneNumberUtils.normalizeAndValidate("abc-1234", "Phone", true));
        assertThrows(BadRequestException.class,
                () -> PhoneNumberUtils.normalizeAndValidate("1234567890123456", "Phone", true));
    }

    @Test
    void convertsToDialableUriFormat() {
        assertEquals("+919876543210", PhoneNumberUtils.toDialable("+91 98765-43210"));
        assertEquals("5552345678", PhoneNumberUtils.toDialable("(555) 234-5678"));
    }
}
