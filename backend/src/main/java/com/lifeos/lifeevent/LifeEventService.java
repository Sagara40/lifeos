package com.lifeos.lifeevent;

import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.family.FamilyService;
import com.lifeos.user.UserStreakService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.*;

@Service
public class LifeEventService {
    private static final Set<String> VALID_CATEGORIES = Set.of(
            "CAREER", "FINANCE", "EDUCATION", "TRAVEL", "VEHICLE", "HOME", "PERSONAL", "HEALTH"
    );

    private final LifeEventRepository eventRepository;
    private final TaskRepository taskRepository;
    private final FamilyService familyService;
    private final UserStreakService streakService;

    public LifeEventService(
            LifeEventRepository eventRepository,
            TaskRepository taskRepository,
            FamilyService familyService,
            UserStreakService streakService
    ) {
        this.eventRepository = eventRepository;
        this.taskRepository = taskRepository;
        this.familyService = familyService;
        this.streakService = streakService;
    }

    public List<LifeEventDtos.LifeEventView> list(UUID userId, String category) {
        Set<UUID> groups = familyService.accessibleGroupIds(userId);
        List<LifeEventEntity> events = groups.isEmpty()
                ? eventRepository.findByUserIdOrderByCreatedAtDesc(userId)
                : eventRepository.findAccessible(userId, groups);

        return events.stream()
                .filter(e -> category == null || category.isBlank() || e.getCategory().equalsIgnoreCase(category))
                .map(e -> LifeEventDtos.LifeEventView.from(e, tasksForEvent(e.getId())))
                .toList();
    }

    public LifeEventDtos.LifeEventView get(UUID userId, UUID eventId) {
        LifeEventEntity e = requireAccessible(userId, eventId);
        return LifeEventDtos.LifeEventView.from(e, tasksForEvent(eventId));
    }

    @Transactional
    public LifeEventDtos.LifeEventView create(UUID userId, LifeEventDtos.CreateLifeEventRequest req) {
        String cat = req.category().trim().toUpperCase();
        if (!VALID_CATEGORIES.contains(cat)) {
            throw new BadRequestException("Invalid life event category: " + cat);
        }
        if (req.familyGroupId() != null && !familyService.isMember(userId, req.familyGroupId())) {
            throw new ForbiddenException("You are not a member of this family group");
        }
        LifeEventEntity e = new LifeEventEntity();
        e.setId(UUID.randomUUID());
        e.setUserId(userId);
        e.setFamilyGroupId(req.familyGroupId());
        e.setTitle(req.title().trim());
        e.setDescription(req.description());
        e.setCategory(cat);
        e.setStatus(req.status() != null && !req.status().isBlank() ? req.status().toUpperCase() : "PLANNED");
        e.setEventDate(req.eventDate());
        e.setTargetDate(req.targetDate());
        e.setCreatedAt(Instant.now());
        e.setUpdatedAt(Instant.now());
        eventRepository.save(e);
        streakService.recordActivity(userId, 15);
        return LifeEventDtos.LifeEventView.from(e, List.of());
    }

    @Transactional
    public LifeEventDtos.LifeEventView update(UUID userId, UUID eventId, LifeEventDtos.UpdateLifeEventRequest req) {
        LifeEventEntity e = requireAccessible(userId, eventId);
        if (req.title() != null && !req.title().isBlank()) e.setTitle(req.title().trim());
        if (req.description() != null) e.setDescription(req.description());
        if (req.category() != null && !req.category().isBlank()) {
            String cat = req.category().trim().toUpperCase();
            if (!VALID_CATEGORIES.contains(cat)) {
                throw new BadRequestException("Invalid life event category: " + cat);
            }
            e.setCategory(cat);
        }
        if (req.status() != null && !req.status().isBlank()) e.setStatus(req.status().toUpperCase());
        if (req.eventDate() != null) e.setEventDate(req.eventDate());
        if (req.targetDate() != null) e.setTargetDate(req.targetDate());
        if (req.progressPercent() != null) e.setProgressPercent(Math.max(0, Math.min(100, req.progressPercent())));
        e.setUpdatedAt(Instant.now());
        eventRepository.save(e);
        return LifeEventDtos.LifeEventView.from(e, tasksForEvent(eventId));
    }

    @Transactional
    public void delete(UUID userId, UUID eventId) {
        LifeEventEntity e = requireAccessible(userId, eventId);
        if (!e.getUserId().equals(userId)) {
            throw new ForbiddenException("Only the creator can delete this life event");
        }
        eventRepository.delete(e);
    }

    @Transactional
    public void recalculateProgress(UUID eventId) {
        if (eventId == null) return;
        eventRepository.findById(eventId).ifPresent(event -> {
            List<TaskEntity> tasks = taskRepository.findByLifeEventIdOrderBySortOrderAscCreatedAtAsc(eventId);
            if (tasks.isEmpty()) return;
            long done = tasks.stream().filter(t -> "DONE".equals(t.getStatus())).count();
            int pct = (int) Math.round((done * 100.0) / tasks.size());
            event.setProgressPercent(pct);
            if (pct == 100) {
                event.setStatus("COMPLETED");
            } else if (pct > 0 && "PLANNED".equals(event.getStatus())) {
                event.setStatus("IN_PROGRESS");
            }
            event.setUpdatedAt(Instant.now());
            eventRepository.save(event);
        });
    }

    public LifeEventEntity requireAccessible(UUID userId, UUID eventId) {
        LifeEventEntity e = eventRepository.findById(eventId)
                .orElseThrow(() -> new ResourceNotFoundException("Life event not found"));
        boolean ok = e.getUserId().equals(userId)
                || (e.getFamilyGroupId() != null && familyService.isMember(userId, e.getFamilyGroupId()));
        if (!ok) {
            throw new ForbiddenException("You do not have access to this life event");
        }
        return e;
    }

    private List<TaskDtos.TaskView> tasksForEvent(UUID eventId) {
        return taskRepository.findByLifeEventIdOrderBySortOrderAscCreatedAtAsc(eventId).stream()
                .map(TaskDtos.TaskView::from)
                .toList();
    }
}
