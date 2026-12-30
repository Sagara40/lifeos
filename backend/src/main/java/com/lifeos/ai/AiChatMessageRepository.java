package com.lifeos.ai;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;

public interface AiChatMessageRepository extends JpaRepository<AiChatMessageEntity, UUID> {
    List<AiChatMessageEntity> findByUserIdAndConversationIdOrderByCreatedAtAsc(UUID userId, UUID conversationId);
    List<AiChatMessageEntity> findTop30ByUserIdOrderByCreatedAtDesc(UUID userId);
}
