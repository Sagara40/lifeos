package com.lifeos.family;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface FamilyGroupRepository extends JpaRepository<FamilyGroupEntity, UUID> {
    List<FamilyGroupEntity> findByOwnerId(UUID ownerId);
}
