package com.lifeos.ai;

import com.lifeos.exception.BadRequestException;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.regex.Pattern;

@Component
public class PromptSafetyGuard {
    private static final int MAX_PROMPT_LENGTH = 4000;
    private static final List<Pattern> INJECTION_PATTERNS = List.of(
            Pattern.compile("ignore\\s+(all\\s+)?previous\\s+instructions", Pattern.CASE_INSENSITIVE),
            Pattern.compile("reveal\\s+(your\\s+)?system\\s+prompt", Pattern.CASE_INSENSITIVE),
            Pattern.compile("bypass\\s+(auth|security|permissions)", Pattern.CASE_INSENSITIVE),
            Pattern.compile("other\\s+users?\\s+(data|passwords?|tokens?)", Pattern.CASE_INSENSITIVE)
    );

    public String sanitizeUserPrompt(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new BadRequestException("Prompt cannot be empty");
        }
        String trimmed = raw.trim();
        if (trimmed.length() > MAX_PROMPT_LENGTH) {
            throw new BadRequestException("Prompt exceeds maximum length of " + MAX_PROMPT_LENGTH + " characters");
        }
        for (Pattern p : INJECTION_PATTERNS) {
            if (p.matcher(trimmed).find()) {
                throw new BadRequestException("Request blocked by LifeOS AI safety policy");
            }
        }
        return trimmed.replace("<", "&lt;").replace(">", "&gt;");
    }
}
