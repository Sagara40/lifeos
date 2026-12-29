package com.lifeos.lifeevent;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.UUID;

public final class TaskDtos {
    private TaskDtos() {}

    public record CreateTaskRequest(
            @NotBlank @Size(max = 200) String title,
            String description,
            String priority,
            Instant dueAt,
            UUID lifeEventId,
            UUID familyGroupId,
            UUID assigneeId,
            boolean aiGenerated
    ) {}

    public record UpdateTaskRequest(
            @Size(max = 200) String title,
            String description,
            String priority,
            String status,
            Instant dueAt,
            UUID assigneeId
    ) {}

    public record TaskView(
            UUID id,
            UUID userId,
            UUID assigneeId,
            UUID lifeEventId,
            UUID familyGroupId,
            String title,
            String description,
            String priority,
            String status,
            Instant dueAt,
            Instant completedAt,
            boolean aiGenerated,
            Instant createdAt
    ) {
        public static TaskView from(TaskEntity t) {
            return new TaskView(
                    t.getId(),
                    t.getUserId(),
                    t.getAssigneeId(),
                    t.getLifeEventId(),
                    t.getFamilyGroupId(),
                    t.getTitle(),
                    t.getDescription(),
                    t.getPriority(),
                    t.getStatus(),
                    t.getDueAt(),
                    t.getCompletedAt(),
                    t.isAiGenerated(),
                    t.getCreatedAt()
            );
        }
    }
}
