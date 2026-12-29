package com.lifeos.ai;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface AiActionProposalRepository extends JpaRepository<AiActionProposalEntity, UUID> {
    List<AiActionProposalEntity> findByUserIdOrderByCreatedAtDesc(UUID userId);
}
