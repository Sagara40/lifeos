package com.lifeos.user;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface AchievementRepository extends JpaRepository<AchievementEntity, UUID> {
    List<AchievementEntity> findByUserIdOrderByUnlockedAtDesc(UUID userId);
    boolean existsByUserIdAndCode(UUID userId, String code);
}
