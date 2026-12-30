package com.lifeos.ai;

import java.util.Optional;

public interface LlmProvider {
    String providerName();
    String modelName();
    boolean isConfigured();
    Optional<String> complete(String systemPrompt, String userPrompt);
}
