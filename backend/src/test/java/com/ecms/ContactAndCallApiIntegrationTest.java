package com.ecms;

import com.ecms.dto.ContactRequest;
import com.ecms.dto.InitiateCallRequest;
import com.ecms.models.CallPlatform;
import com.ecms.models.CallingMethod;
import com.ecms.repositories.ContactCategoryRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ContactAndCallApiIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private ContactCategoryRepository categoryRepository;

    @Test
    void fullContactLifecycleAndSingleCallLogging() throws Exception {
        Long categoryId = categoryRepository.findAll().getFirst().getId();

        // 1. Health endpoint works
        mockMvc.perform(get("/api/v1/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));

        // 2. Create contact
        ContactRequest request = new ContactRequest(
                "Test Doctor",
                "+91 98765 00001",
                "011-22334455",
                categoryId,
                "Family Doctor",
                "12 Clinic Road",
                "Available 24x7",
                true
        );

        String createdJson = mockMvc.perform(post("/api/v1/contacts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("Test Doctor"))
                .andReturn().getResponse().getContentAsString();

        Long contactId = objectMapper.readTree(createdJson).get("id").asLong();

        // 3. Search contact
        mockMvc.perform(get("/api/v1/contacts").param("query", "Doctor"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value(contactId));

        // 4. Initiate ONE individual call
        InitiateCallRequest callReq = new InitiateCallRequest(
                CallPlatform.WINDOWS,
                CallingMethod.TEL_LINK,
                false,
                "Manual test call"
        );
        mockMvc.perform(post("/api/v1/contacts/" + contactId + "/call")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(callReq)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.callingMethod").value("TEL_LINK"))
                .andExpect(jsonPath("$.dialUri").value("tel:+919876500001"));

        // 5. Verify call history logged
        mockMvc.perform(get("/api/v1/call-history"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].contactName").value("Test Doctor"));

        // 6. Verify dashboard summary reflects contact & call
        mockMvc.perform(get("/api/v1/dashboard/summary"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalContacts").value(1))
                .andExpect(jsonPath("$.totalCalls").value(1));

        // 7. Reject invalid phone number
        ContactRequest bad = new ContactRequest(
                "Invalid Contact", "abc-not-a-phone", null, categoryId, "Friend", null, null, false);
        mockMvc.perform(post("/api/v1/contacts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(bad)))
                .andExpect(status().isBadRequest());

        // 8. Delete contact preserves call history
        mockMvc.perform(delete("/api/v1/contacts/" + contactId))
                .andExpect(status().isNoContent());

        mockMvc.perform(get("/api/v1/call-history"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].contactName").value("Test Doctor"));
    }
}
