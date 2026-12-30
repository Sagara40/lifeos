package com.lifeos.ai;

import org.springframework.data.jpa.repository.JpaRepository;
import java.time.Instant;
import java.util.UUID;

public interface AiUsageLogRepository extends JpaRepository<AiUsageLogEntity, UUID> {
    long countByUserIdAndCreatedAtAfter(UUID userId, Instant after);
}
