package com.lifeos.goal;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public final class GoalDtos {
    private GoalDtos() {}

    public record CreateGoalRequest(
            @NotBlank @Size(max = 160) String title,
            String description,
            String category,
            @Positive Double targetValue,
            Double currentValue,
            String unit,
            LocalDate targetDate
    ) {}

    public record UpdateGoalRequest(
            @Size(max = 160) String title,
            String description,
            String category,
            @Positive Double targetValue,
            Double currentValue,
            String unit,
            LocalDate targetDate,
            String status
    ) {}

    public record ProgressRequest(
            double delta,
            Double absoluteValue
    ) {}

    public record GoalView(
            UUID id,
            UUID userId,
            String title,
            String description,
            String category,
            double targetValue,
            double currentValue,
            int progressPercent,
            String unit,
            LocalDate targetDate,
            String status,
            Instant createdAt
    ) {
        public static GoalView from(GoalEntity g) {
            int pct = g.getTargetValue() <= 0
                    ? 0
                    : (int) Math.min(100, Math.round((g.getCurrentValue() * 100.0) / g.getTargetValue()));
            return new GoalView(
                    g.getId(),
                    g.getUserId(),
                    g.getTitle(),
                    g.getDescription(),
                    g.getCategory(),
                    g.getTargetValue(),
                    g.getCurrentValue(),
                    pct,
                    g.getUnit(),
                    g.getTargetDate(),
                    g.getStatus(),
                    g.getCreatedAt()
            );
        }
    }
}
