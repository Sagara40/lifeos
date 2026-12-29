package com.lifeos.lifeevent;

import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.family.FamilyService;
import com.lifeos.user.UserStreakService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Service
public class TaskService {
    private final TaskRepository taskRepository;
    private final LifeEventService lifeEventService;
    private final FamilyService familyService;
    private final UserStreakService streakService;

    public TaskService(
            TaskRepository taskRepository,
            LifeEventService lifeEventService,
            FamilyService familyService,
            UserStreakService streakService
    ) {
        this.taskRepository = taskRepository;
        this.lifeEventService = lifeEventService;
        this.familyService = familyService;
        this.streakService = streakService;
    }

    public List<TaskDtos.TaskView> list(UUID userId, String status) {
        Set<UUID> groups = familyService.accessibleGroupIds(userId);
        List<TaskEntity> tasks = groups.isEmpty()
                ? taskRepository.findByUserIdOrderByCreatedAtDesc(userId)
                : taskRepository.findAccessible(userId, groups);

        return tasks.stream()
                .filter(t -> status == null || status.isBlank() || t.getStatus().equalsIgnoreCase(status))
                .map(TaskDtos.TaskView::from)
                .toList();
    }

    @Transactional
    public TaskDtos.TaskView create(UUID userId, TaskDtos.CreateTaskRequest req) {
        if (req.lifeEventId() != null) {
            lifeEventService.requireAccessible(userId, req.lifeEventId());
        }
        if (req.familyGroupId() != null && !familyService.canEditGroupTasks(userId, req.familyGroupId())) {
            throw new ForbiddenException("You do not have permission to create tasks in this family group");
        }
        TaskEntity t = new TaskEntity();
        t.setId(UUID.randomUUID());
        t.setUserId(userId);
        t.setAssigneeId(req.assigneeId());
        t.setLifeEventId(req.lifeEventId());
        t.setFamilyGroupId(req.familyGroupId());
        t.setTitle(req.title().trim());
        t.setDescription(req.description());
        t.setPriority(req.priority() != null && !req.priority().isBlank() ? req.priority().toUpperCase() : "MEDIUM");
        t.setStatus("TODO");
        t.setDueAt(req.dueAt());
        t.setAiGenerated(req.aiGenerated());
        t.setCreatedAt(Instant.now());
        t.setUpdatedAt(Instant.now());
        taskRepository.save(t);
        lifeEventService.recalculateProgress(t.getLifeEventId());
        streakService.recordActivity(userId, 5);
        return TaskDtos.TaskView.from(t);
    }

    @Transactional
    public TaskDtos.TaskView update(UUID userId, UUID taskId, TaskDtos.UpdateTaskRequest req) {
        TaskEntity t = requireEditable(userId, taskId);
        if (req.title() != null && !req.title().isBlank()) t.setTitle(req.title().trim());
        if (req.description() != null) t.setDescription(req.description());
        if (req.priority() != null && !req.priority().isBlank()) t.setPriority(req.priority().toUpperCase());
        if (req.dueAt() != null) t.setDueAt(req.dueAt());
        if (req.assigneeId() != null) t.setAssigneeId(req.assigneeId());
        if (req.status() != null && !req.status().isBlank()) {
            String next = req.status().toUpperCase();
            boolean newlyDone = !"DONE".equals(t.getStatus()) && "DONE".equals(next);
            t.setStatus(next);
            t.setCompletedAt("DONE".equals(next) ? Instant.now() : null);
            if (newlyDone) {
                streakService.recordActivity(userId, 20);
            }
        }
        t.setUpdatedAt(Instant.now());
        taskRepository.save(t);
        lifeEventService.recalculateProgress(t.getLifeEventId());
        return TaskDtos.TaskView.from(t);
    }

    @Transactional
    public TaskDtos.TaskView toggle(UUID userId, UUID taskId) {
        TaskEntity t = requireEditable(userId, taskId);
        boolean nextDone = !"DONE".equals(t.getStatus());
        t.setStatus(nextDone ? "DONE" : "TODO");
        t.setCompletedAt(nextDone ? Instant.now() : null);
        t.setUpdatedAt(Instant.now());
        taskRepository.save(t);
        lifeEventService.recalculateProgress(t.getLifeEventId());
        if (nextDone) {
            streakService.recordActivity(userId, 20);
        }
        return TaskDtos.TaskView.from(t);
    }

    @Transactional
    public void delete(UUID userId, UUID taskId) {
        TaskEntity t = requireEditable(userId, taskId);
        UUID eventId = t.getLifeEventId();
        taskRepository.delete(t);
        lifeEventService.recalculateProgress(eventId);
    }

    private TaskEntity requireEditable(UUID userId, UUID taskId) {
        TaskEntity t = taskRepository.findById(taskId)
                .orElseThrow(() -> new ResourceNotFoundException("Task not found"));
        boolean ok = t.getUserId().equals(userId)
                || userId.equals(t.getAssigneeId())
                || (t.getFamilyGroupId() != null && familyService.canEditGroupTasks(userId, t.getFamilyGroupId()));
        if (!ok) {
            throw new ForbiddenException("You do not have permission to modify this task");
        }
        return t;
    }
}
