package com.lifeos.ai;

import com.lifeos.exception.BadRequestException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

@Service
public class AiRateLimiter {
    private final AiUsageLogRepository usageLogRepository;
    private final int maxRequestsPerHour;

    public AiRateLimiter(
            AiUsageLogRepository usageLogRepository,
            @Value("${lifeos.ai.max-requests-per-hour:60}") int maxRequestsPerHour
    ) {
        this.usageLogRepository = usageLogRepository;
        this.maxRequestsPerHour = maxRequestsPerHour;
    }

    public void checkQuota(UUID userId) {
        long count = usageLogRepository.countByUserIdAndCreatedAtAfter(
                userId, Instant.now().minus(1, ChronoUnit.HOURS)
        );
        if (count >= maxRequestsPerHour) {
            throw new BadRequestException("Hourly AI request limit reached (" + maxRequestsPerHour + "/hr). Please try again shortly.");
        }
    }

    public void recordUsage(UUID userId, String provider, String model, String operation, int estTokens, long latencyMs, boolean success) {
        AiUsageLogEntity log = new AiUsageLogEntity();
        log.setId(UUID.randomUUID());
        log.setUserId(userId);
        log.setProvider(provider);
        log.setModel(model);
        log.setOperation(operation);
        log.setTokensEstimated(estTokens);
        log.setLatencyMs(latencyMs);
        log.setSuccess(success);
        log.setCreatedAt(Instant.now());
        usageLogRepository.save(log);
    }
}
