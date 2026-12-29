package com.lifeos.dashboard;

import com.lifeos.ai.AiDtos;
import com.lifeos.lifeevent.LifeEventDtos;
import com.lifeos.lifeevent.TaskDtos;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.user.AuthDtos;
import com.lifeos.vault.DocumentDtos;

import java.time.Instant;
import java.util.List;
import java.util.Map;

public final class DashboardDtos {
    private DashboardDtos() {}

    public record AchievementView(
            String code,
            String title,
            String description,
            Instant unlockedAt
    ) {}

    public record DashboardStats(
            int totalTasks,
            int completedTasks,
            int completionRatePercent,
            int activeLifeEvents,
            int totalDocuments,
            int expiringSoonDocuments,
            int activeReminders
    ) {}

    public record DashboardResponse(
            AuthDtos.UserProfile profile,
            DashboardStats stats,
            Map<String, Integer> categoryProgress,
            List<TaskDtos.TaskView> todayTasks,
            List<LifeEventDtos.LifeEventView> upcomingEvents,
            List<ReminderDtos.ReminderView> upcomingReminders,
            List<DocumentDtos.DocumentView> expiringDocuments,
            List<AchievementView> achievements,
            List<AiDtos.SuggestionView> suggestions
    ) {}
}
