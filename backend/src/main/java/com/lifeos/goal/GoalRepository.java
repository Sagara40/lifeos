package com.lifeos.goal;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.UUID;

public interface GoalRepository extends JpaRepository<GoalEntity, UUID> {
    List<GoalEntity> findByUserIdAndStatus(UUID userId, String status);

    @Query("""
            SELECT g FROM GoalEntity g
            WHERE g.userId = :userId
              AND (:category IS NULL OR UPPER(g.category) = UPPER(:category))
              AND (:status IS NULL OR UPPER(g.status) = UPPER(:status))
            """)
    Page<GoalEntity> findFiltered(
            @Param("userId") UUID userId,
            @Param("category") String category,
            @Param("status") String status,
            Pageable pageable
    );
}
