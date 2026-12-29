package com.lifeos.lifeevent;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface TaskRepository extends JpaRepository<TaskEntity, UUID> {
    @Query("SELECT t FROM TaskEntity t WHERE t.userId = :userId OR t.assigneeId = :userId OR (t.familyGroupId IS NOT NULL AND t.familyGroupId IN :groupIds) ORDER BY t.sortOrder ASC, t.createdAt DESC")
    List<TaskEntity> findAccessible(@Param("userId") UUID userId, @Param("groupIds") Collection<UUID> groupIds);

    List<TaskEntity> findByLifeEventIdOrderBySortOrderAscCreatedAtAsc(UUID lifeEventId);
    List<TaskEntity> findByUserIdOrderByCreatedAtDesc(UUID userId);
}
