package com.lifeos.lifeevent;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface LifeEventRepository extends JpaRepository<LifeEventEntity, UUID> {
    @Query("SELECT e FROM LifeEventEntity e WHERE e.userId = :userId OR (e.familyGroupId IS NOT NULL AND e.familyGroupId IN :groupIds) ORDER BY e.createdAt DESC")
    List<LifeEventEntity> findAccessible(@Param("userId") UUID userId, @Param("groupIds") Collection<UUID> groupIds);

    List<LifeEventEntity> findByUserIdOrderByCreatedAtDesc(UUID userId);
}
