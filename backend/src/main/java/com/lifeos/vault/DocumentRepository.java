package com.lifeos.vault;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface DocumentRepository extends JpaRepository<DocumentEntity, UUID> {
    @Query("SELECT d FROM DocumentEntity d WHERE d.userId = :userId OR (d.familyGroupId IS NOT NULL AND d.familyGroupId IN :groupIds) ORDER BY d.createdAt DESC")
    List<DocumentEntity> findAccessible(@Param("userId") UUID userId, @Param("groupIds") Collection<UUID> groupIds);

    List<DocumentEntity> findByUserIdOrderByCreatedAtDesc(UUID userId);
}
