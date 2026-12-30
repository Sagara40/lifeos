package com.lifeos.ai;

import jakarta.validation.constraints.NotBlank;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class AiDtos {
    private AiDtos() {}

    public record ChatRequest(
            @NotBlank String message,
            UUID conversationId
    ) {}

    public record ChecklistRequest(
            @NotBlank String scenario,
            String category,
            Instant targetDate
    ) {}

    public record ProposedTask(
            String title,
            String priority,
            String description
    ) {}

    public record ProposalPayload(
            String eventTitle,
            String category,
            String eventDescription,
            Instant targetDate,
            List<ProposedTask> tasks,
            String reminderTitle,
            Instant remindAt,
            String recurrence
    ) {}

    public record ConfirmProposalRequest(
            ProposalPayload editedPayload
    ) {}

    public record ProposalView(
            UUID id,
            UUID conversationId,
            String assistantMessage,
            String actionType,
            ProposalPayload payload,
            String status,
            boolean requiresConfirmation,
            Instant createdAt,
            Instant executedAt
    ) {}

    public record ChatMessageView(
            UUID id,
            UUID conversationId,
            String role,
            String content,
            UUID proposalId,
            Instant createdAt
    ) {}

    public record SuggestionView(
            String title,
            String description,
            String category,
            String suggestedPrompt
    ) {}

    public record DashboardInsightsView(
            String weeklySummary,
            int overdueTasksCount,
            int upcomingDeadlinesCount,
            int unfinishedGoalsCount,
            List<String> highlights,
            List<SuggestionView> nextActions
    ) {}

    public record DocumentIntelligenceView(
            String summary,
            String suggestedCategory,
            String detectedExpiryDate,
            List<String> importantDates,
            String suggestedReminderTitle
    ) {}

    public record AiStatusView(
            String provider,
            String model,
            boolean externalProviderConfigured
    ) {}
}
