package com.lifeos.notification;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.google.auth.oauth2.GoogleCredentials;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.io.ByteArrayInputStream;
import java.io.FileInputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;

@Service
public class FcmNotificationService {
    private static final Logger log = LoggerFactory.getLogger(FcmNotificationService.class);
    private static final String FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";

    private final String credentialsPath;
    private final String credentialsJson;
    private final ObjectMapper objectMapper;
    private final RestClient restClient;
    private GoogleCredentials credentials;
    private String projectId;

    public FcmNotificationService(
            @Value("${lifeos.firebase.credentials-path:}") String credentialsPath,
            @Value("${lifeos.firebase.credentials-json:}") String credentialsJson,
            ObjectMapper objectMapper
    ) {
        this.credentialsPath = credentialsPath;
        this.credentialsJson = credentialsJson;
        this.objectMapper = objectMapper;
        this.restClient = RestClient.create();
    }

    @PostConstruct
    public void init() {
        try {
            byte[] raw = null;
            if (credentialsJson != null && !credentialsJson.isBlank()) {
                raw = credentialsJson.getBytes(StandardCharsets.UTF_8);
            } else if (credentialsPath != null && !credentialsPath.isBlank()) {
                try (InputStream is = new FileInputStream(credentialsPath)) {
                    raw = is.readAllBytes();
                }
            }
            if (raw != null) {
                JsonNode node = objectMapper.readTree(raw);
                this.projectId = node.path("project_id").asText(null);
                this.credentials = GoogleCredentials.fromStream(new ByteArrayInputStream(raw))
                        .createScoped(List.of(FCM_SCOPE));
                log.info("FCM HTTP v1 initialized for project {}", projectId);
            } else {
                log.info("Firebase credentials not configured; FCM notifications will be logged only");
            }
        } catch (Exception ex) {
            log.warn("Could not initialize FCM credentials: {}", ex.getMessage());
        }
    }

    public boolean sendPush(String fcmToken, String title, String body) {
        if (fcmToken == null || fcmToken.isBlank()) {
            return false;
        }
        if (credentials == null || projectId == null || projectId.isBlank()) {
            log.info("[FCM-DEV] To={} | Title='{}' | Body='{}'", fcmToken, title, body);
            return true;
        }
        try {
            credentials.refreshIfExpired();
            String accessToken = credentials.getAccessToken().getTokenValue();
            String url = "https://fcm.googleapis.com/v1/projects/" + projectId + "/messages:send";
            Map<String, Object> payload = Map.of(
                    "message", Map.of(
                            "token", fcmToken,
                            "notification", Map.of("title", title, "body", body)
                    )
            );
            restClient.post()
                    .uri(url)
                    .header("Authorization", "Bearer " + accessToken)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .toBodilessEntity();
            return true;
        } catch (Exception ex) {
            log.warn("Failed to send FCM push: {}", ex.getMessage());
            return false;
        }
    }
}
