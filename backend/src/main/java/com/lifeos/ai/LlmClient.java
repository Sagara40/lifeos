package com.lifeos.ai;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;
import java.util.Optional;

@Component
public class LlmClient {
    private static final Logger log = LoggerFactory.getLogger(LlmClient.class);

    private final String provider;
    private final String apiUrl;
    private final String apiKey;
    private final String model;
    private final RestClient restClient;

    public LlmClient(
            @Value("${lifeos.ai.provider:openai-compatible}") String provider,
            @Value("${lifeos.ai.api-url:https://api.openai.com/v1/chat/completions}") String apiUrl,
            @Value("${lifeos.ai.api-key:}") String apiKey,
            @Value("${lifeos.ai.model:gpt-4o-mini}") String model
    ) {
        this.provider = provider;
        this.apiUrl = apiUrl;
        this.apiKey = apiKey;
        this.model = model;
        this.restClient = RestClient.create();
    }

    public boolean isConfigured() {
        return apiKey != null && !apiKey.isBlank() && !"fallback".equalsIgnoreCase(provider);
    }

    @SuppressWarnings("unchecked")
    public Optional<String> complete(String systemPrompt, String userPrompt) {
        if (!isConfigured()) {
            return Optional.empty();
        }
        try {
            if ("gemini".equalsIgnoreCase(provider)) {
                String url = "https://generativelanguage.googleapis.com/v1beta/models/" + model
                        + ":generateContent?key=" + apiKey;
                Map<String, Object> body = Map.of(
                        "contents", List.of(Map.of(
                                "parts", List.of(Map.of("text", systemPrompt + "\n\nUser: " + userPrompt))
                        ))
                );
                Map<String, Object> resp = restClient.post()
                        .uri(url)
                        .contentType(MediaType.APPLICATION_JSON)
                        .body(body)
                        .retrieve()
                        .body(Map.class);
                if (resp != null && resp.get("candidates") instanceof List<?> cands && !cands.isEmpty()) {
                    Map<?, ?> first = (Map<?, ?>) cands.get(0);
                    Map<?, ?> content = (Map<?, ?>) first.get("content");
                    List<?> parts = (List<?>) content.get("parts");
                    if (!parts.isEmpty()) {
                        return Optional.ofNullable(String.valueOf(((Map<?, ?>) parts.get(0)).get("text")));
                    }
                }
            } else {
                Map<String, Object> body = Map.of(
                        "model", model,
                        "temperature", 0.3,
                        "messages", List.of(
                                Map.of("role", "system", "content", systemPrompt),
                                Map.of("role", "user", "content", userPrompt)
                        )
                );
                Map<String, Object> resp = restClient.post()
                        .uri(apiUrl)
                        .header("Authorization", "Bearer " + apiKey)
                        .contentType(MediaType.APPLICATION_JSON)
                        .body(body)
                        .retrieve()
                        .body(Map.class);
                if (resp != null && resp.get("choices") instanceof List<?> choices && !choices.isEmpty()) {
                    Map<?, ?> first = (Map<?, ?>) choices.get(0);
                    Map<?, ?> msg = (Map<?, ?>) first.get("message");
                    return Optional.ofNullable(String.valueOf(msg.get("content")));
                }
            }
        } catch (Exception ex) {
            log.warn("LLM API call failed, using deterministic fallback: {}", ex.getMessage());
        }
        return Optional.empty();
    }
}
