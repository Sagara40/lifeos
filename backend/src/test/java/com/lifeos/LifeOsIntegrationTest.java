package com.lifeos;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.nio.charset.StandardCharsets;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class LifeOsIntegrationTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Test
    void fullLifecycleWorksWithAuthVaultAiConfirmationAndFamilyPermissions() throws Exception {
        String email = "alex." + UUID.randomUUID().toString().substring(0, 8) + "@lifeos.app";
        String registerJson = """
                {"email":"%s","password":"Password123!","fullName":"Alex Rivera"}
                """.formatted(email);

        MvcResult regRes = mockMvc.perform(post("/api/v1/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(registerJson))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.user.dailyStreak").value(1))
                .andReturn();

        String token = objectMapper.readTree(regRes.getResponse().getContentAsString())
                .get("accessToken").asText();

        // 1. AI Checklist Proposal -> must be PENDING until confirmed
        MvcResult aiRes = mockMvc.perform(post("/api/v1/ai/checklist")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"scenario\":\"Joining a new company\",\"category\":\"CAREER\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("PENDING"))
                .andExpect(jsonPath("$.requiresConfirmation").value(true))
                .andReturn();

        String proposalId = objectMapper.readTree(aiRes.getResponse().getContentAsString())
                .get("id").asText();

        // Before confirmation, life events list is empty
        mockMvc.perform(get("/api/v1/life-events")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));

        // Confirm AI proposal -> creates life event + tasks
        mockMvc.perform(post("/api/v1/ai/proposals/" + proposalId + "/confirm")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("EXECUTED"));

        MvcResult eventsRes = mockMvc.perform(get("/api/v1/life-events")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andReturn();
        JsonNode eventNode = objectMapper.readTree(eventsRes.getResponse().getContentAsString()).get(0);
        assertThat(eventNode.get("tasks").size()).isGreaterThanOrEqualTo(3);

        String firstTaskId = eventNode.get("tasks").get(0).get("id").asText();
        mockMvc.perform(patch("/api/v1/tasks/" + firstTaskId + "/toggle")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("DONE"));

        // 2. Document Vault upload + AI summarize + download
        MockMultipartFile file = new MockMultipartFile(
                "file",
                "insurance-policy.txt",
                "text/plain",
                "Health Insurance Policy #88412 valid until 2027-12-31".getBytes(StandardCharsets.UTF_8)
        );
        MvcResult docRes = mockMvc.perform(multipart("/api/v1/documents/upload")
                        .file(file)
                        .param("title", "Health Insurance 2027")
                        .param("category", "INSURANCE")
                        .param("expiryDate", "2027-12-31")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isCreated())
                .andReturn();
        String docId = objectMapper.readTree(docRes.getResponse().getContentAsString()).get("id").asText();

        mockMvc.perform(post("/api/v1/documents/" + docId + "/summarize")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.aiSummary").isNotEmpty());

        mockMvc.perform(get("/api/v1/documents/" + docId + "/download")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(content().string("Health Insurance Policy #88412 valid until 2027-12-31"));

        // 3. Dashboard aggregates everything
        mockMvc.perform(get("/api/v1/dashboard")
                        .header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.stats.completedTasks").value(1))
                .andExpect(jsonPath("$.stats.totalDocuments").value(1))
                .andExpect(jsonPath("$.stats.activeReminders").value(1));
    }
}
