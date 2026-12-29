package com.lifeos.reminder;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.UUID;

public final class ReminderDtos {
    private ReminderDtos() {}

    public record CreateReminderRequest(
            @NotBlank @Size(max = 200) String title,
            String notes,
            @NotNull Instant remindAt,
            String recurrence,
            UUID lifeEventId,
            UUID documentId,
            UUID taskId
    ) {}

    public record UpdateReminderRequest(
            @Size(max = 200) String title,
            String notes,
            Instant remindAt,
            String recurrence,
            String status
    ) {}

    public record SnoozeRequest(int minutes) {}

    public record ReminderView(
            UUID id,
            UUID userId,
            UUID lifeEventId,
            UUID documentId,
            UUID taskId,
            String title,
            String notes,
            Instant remindAt,
            String recurrence,
            String status,
            Instant lastNotifiedAt,
            Instant createdAt
    ) {
        public static ReminderView from(ReminderEntity r) {
            return new ReminderView(
                    r.getId(),
                    r.getUserId(),
                    r.getLifeEventId(),
                    r.getDocumentId(),
                    r.getTaskId(),
                    r.getTitle(),
                    r.getNotes(),
                    r.getRemindAt(),
                    r.getRecurrence(),
                    r.getStatus(),
                    r.getLastNotifiedAt(),
                    r.getCreatedAt()
            );
        }
    }
}
