package com.lifeos.dashboard;

import com.lifeos.ai.AiAssistantService;
import com.lifeos.lifeevent.LifeEventDtos;
import com.lifeos.lifeevent.LifeEventService;
import com.lifeos.lifeevent.TaskDtos;
import com.lifeos.lifeevent.TaskService;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.reminder.ReminderService;
import com.lifeos.user.AchievementRepository;
import com.lifeos.user.AuthDtos;
import com.lifeos.user.AuthService;
import com.lifeos.vault.DocumentDtos;
import com.lifeos.vault.DocumentService;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.*;

@Service
public class DashboardService {
    private final AuthService authService;
    private final TaskService taskService;
    private final LifeEventService lifeEventService;
    private final ReminderService reminderService;
    private final DocumentService documentService;
    private final AchievementRepository achievementRepository;
    private final AiAssistantService aiAssistantService;

    public DashboardService(
            AuthService authService,
            TaskService taskService,
            LifeEventService lifeEventService,
            ReminderService reminderService,
            DocumentService documentService,
            AchievementRepository achievementRepository,
            AiAssistantService aiAssistantService
    ) {
        this.authService = authService;
        this.taskService = taskService;
        this.lifeEventService = lifeEventService;
        this.reminderService = reminderService;
        this.documentService = documentService;
        this.achievementRepository = achievementRepository;
        this.aiAssistantService = aiAssistantService;
    }

    public DashboardDtos.DashboardResponse getDashboard(UUID userId) {
        AuthDtos.UserProfile profile = authService.getProfile(userId);
        List<TaskDtos.TaskView> tasks = taskService.list(userId, null);
        List<LifeEventDtos.LifeEventView> events = lifeEventService.list(userId, null);
        List<ReminderDtos.ReminderView> reminders = reminderService.list(userId).stream()
                .filter(r -> "ACTIVE".equals(r.status()))
                .toList();
        List<DocumentDtos.DocumentView> docs = documentService.list(userId, null);

        int totalTasks = tasks.size();
        int completedTasks = (int) tasks.stream().filter(t -> "DONE".equals(t.status())).count();
        int rate = totalTasks == 0 ? 0 : (int) Math.round((completedTasks * 100.0) / totalTasks);

        LocalDate horizon = LocalDate.now(ZoneOffset.UTC).plusDays(30);
        List<DocumentDtos.DocumentView> expiring = docs.stream()
                .filter(d -> d.expiryDate() != null && !d.expiryDate().isAfter(horizon))
                .sorted(Comparator.comparing(DocumentDtos.DocumentView::expiryDate))
                .toList();

        Map<String, List<Integer>> catAccumulator = new LinkedHashMap<>();
        for (LifeEventDtos.LifeEventView e : events) {
            catAccumulator.computeIfAbsent(e.category(), k -> new ArrayList<>()).add(e.progressPercent());
        }
        Map<String, Integer> categoryProgress = new LinkedHashMap<>();
        catAccumulator.forEach((k, v) -> categoryProgress.put(k,
                (int) Math.round(v.stream().mapToInt(Integer::intValue).average().orElse(0))));

        List<DashboardDtos.AchievementView> achievements = achievementRepository
                .findByUserIdOrderByUnlockedAtDesc(userId).stream()
                .map(a -> new DashboardDtos.AchievementView(a.getCode(), a.getTitle(), a.getDescription(), a.getUnlockedAt()))
                .toList();

        DashboardDtos.DashboardStats stats = new DashboardDtos.DashboardStats(
                totalTasks,
                completedTasks,
                rate,
                (int) events.stream().filter(e -> !"COMPLETED".equals(e.status()) && !"ARCHIVED".equals(e.status())).count(),
                docs.size(),
                expiring.size(),
                reminders.size()
        );

        return new DashboardDtos.DashboardResponse(
                profile,
                stats,
                categoryProgress,
                tasks.stream().limit(10).toList(),
                events.stream().limit(6).toList(),
                reminders.stream().limit(6).toList(),
                expiring.stream().limit(5).toList(),
                achievements,
                aiAssistantService.personalizedSuggestions(userId)
        );
    }
}
