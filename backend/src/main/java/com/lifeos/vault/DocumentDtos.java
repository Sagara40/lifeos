package com.lifeos.vault;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public final class DocumentDtos {
    private DocumentDtos() {}

    public record DocumentView(
            UUID id,
            UUID userId,
            UUID lifeEventId,
            UUID familyGroupId,
            String title,
            String category,
            String fileName,
            String contentType,
            long fileSize,
            LocalDate expiryDate,
            String aiSummary,
            Instant createdAt
    ) {
        public static DocumentView from(DocumentEntity d) {
            return new DocumentView(
                    d.getId(),
                    d.getUserId(),
                    d.getLifeEventId(),
                    d.getFamilyGroupId(),
                    d.getTitle(),
                    d.getCategory(),
                    d.getFileName(),
                    d.getContentType(),
                    d.getFileSize(),
                    d.getExpiryDate(),
                    d.getAiSummary(),
                    d.getCreatedAt()
            );
        }
    }
}
