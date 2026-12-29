package com.lifeos.lifeevent;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class LifeEventDtos {
    private LifeEventDtos() {}

    public record CreateLifeEventRequest(
            @NotBlank @Size(max = 160) String title,
            String description,
            @NotBlank String category,
            String status,
            Instant eventDate,
            Instant targetDate,
            UUID familyGroupId
    ) {}

    public record UpdateLifeEventRequest(
            @Size(max = 160) String title,
            String description,
            String category,
            String status,
            Instant eventDate,
            Instant targetDate,
            Integer progressPercent
    ) {}

    public record LifeEventView(
            UUID id,
            UUID userId,
            UUID familyGroupId,
            String title,
            String description,
            String category,
            String status,
            Instant eventDate,
            Instant targetDate,
            int progressPercent,
            Instant createdAt,
            List<TaskDtos.TaskView> tasks
    ) {
        public static LifeEventView from(LifeEventEntity e, List<TaskDtos.TaskView> tasks) {
            return new LifeEventView(
                    e.getId(),
                    e.getUserId(),
                    e.getFamilyGroupId(),
                    e.getTitle(),
                    e.getDescription(),
                    e.getCategory(),
                    e.getStatus(),
                    e.getEventDate(),
                    e.getTargetDate(),
                    e.getProgressPercent(),
                    e.getCreatedAt(),
                    tasks
            );
        }
    }
}
