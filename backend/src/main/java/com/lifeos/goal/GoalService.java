package com.lifeos.goal;

import com.lifeos.common.PagedResponse;
import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.user.UserStreakService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Set;
import java.util.UUID;

@Service
public class GoalService {
    private static final Set<String> ALLOWED_SORTS = Set.of("createdAt", "targetDate", "title", "currentValue");
    private final GoalRepository goalRepository;
    private final UserStreakService streakService;

    public GoalService(GoalRepository goalRepository, UserStreakService streakService) {
        this.goalRepository = goalRepository;
        this.streakService = streakService;
    }

    public PagedResponse<GoalDtos.GoalView> list(
            UUID userId, String category, String status, int page, int size, String sortBy, String direction
    ) {
        String safeSort = ALLOWED_SORTS.contains(sortBy) ? sortBy : "createdAt";
        Sort.Direction dir = "asc".equalsIgnoreCase(direction) ? Sort.Direction.ASC : Sort.Direction.DESC;
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.max(1, Math.min(100, size)), Sort.by(dir, safeSort));
        Page<GoalEntity> res = goalRepository.findFiltered(
                userId,
                category == null || category.isBlank() ? null : category,
                status == null || status.isBlank() ? null : status,
                pageable
        );
        return PagedResponse.from(res.map(GoalDtos.GoalView::from));
    }

    public GoalDtos.GoalView get(UUID userId, UUID id) {
        return GoalDtos.GoalView.from(requireOwned(userId, id));
    }

    @Transactional
    public GoalDtos.GoalView create(UUID userId, GoalDtos.CreateGoalRequest req) {
        GoalEntity g = new GoalEntity();
        g.setId(UUID.randomUUID());
        g.setUserId(userId);
        g.setTitle(req.title().trim());
        g.setDescription(req.description());
        g.setCategory(req.category() != null && !req.category().isBlank() ? req.category().toUpperCase() : "PERSONAL");
        g.setTargetValue(req.targetValue() != null ? req.targetValue() : 100.0);
        g.setCurrentValue(req.currentValue() != null ? Math.max(0.0, req.currentValue()) : 0.0);
        g.setUnit(req.unit() != null && !req.unit().isBlank() ? req.unit().trim() : "%");
        g.setTargetDate(req.targetDate());
        g.setStatus(g.getCurrentValue() >= g.getTargetValue() ? "COMPLETED" : "ACTIVE");
        g.setCreatedAt(Instant.now());
        g.setUpdatedAt(Instant.now());
        goalRepository.save(g);
        streakService.recordActivity(userId, 15);
        return GoalDtos.GoalView.from(g);
    }

    @Transactional
    public GoalDtos.GoalView update(UUID userId, UUID id, GoalDtos.UpdateGoalRequest req) {
        GoalEntity g = requireOwned(userId, id);
        if (req.title() != null && !req.title().isBlank()) g.setTitle(req.title().trim());
        if (req.description() != null) g.setDescription(req.description());
        if (req.category() != null && !req.category().isBlank()) g.setCategory(req.category().toUpperCase());
        if (req.targetValue() != null) g.setTargetValue(req.targetValue());
        if (req.currentValue() != null) g.setCurrentValue(Math.max(0.0, req.currentValue()));
        if (req.unit() != null && !req.unit().isBlank()) g.setUnit(req.unit().trim());
        if (req.targetDate() != null) g.setTargetDate(req.targetDate());
        if (req.status() != null && !req.status().isBlank()) g.setStatus(req.status().toUpperCase());
        g.setUpdatedAt(Instant.now());
        return GoalDtos.GoalView.from(goalRepository.save(g));
    }

    @Transactional
    public GoalDtos.GoalView updateProgress(UUID userId, UUID id, GoalDtos.ProgressRequest req) {
        GoalEntity g = requireOwned(userId, id);
        double next = req.absoluteValue() != null ? req.absoluteValue() : g.getCurrentValue() + req.delta();
        if (next < 0) {
            throw new BadRequestException("Goal progress cannot be negative");
        }
        g.setCurrentValue(next);
        boolean newlyCompleted = !"COMPLETED".equals(g.getStatus()) && next >= g.getTargetValue();
        if (next >= g.getTargetValue()) {
            g.setStatus("COMPLETED");
        } else if ("COMPLETED".equals(g.getStatus())) {
            g.setStatus("ACTIVE");
        }
        g.setUpdatedAt(Instant.now());
        goalRepository.save(g);
        streakService.recordActivity(userId, newlyCompleted ? 30 : 10);
        return GoalDtos.GoalView.from(g);
    }

    @Transactional
    public void delete(UUID userId, UUID id) {
        goalRepository.delete(requireOwned(userId, id));
    }

    private GoalEntity requireOwned(UUID userId, UUID id) {
        GoalEntity g = goalRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Goal not found"));
        if (!g.getUserId().equals(userId)) {
            throw new ForbiddenException("You do not own this goal");
        }
        return g;
    }
}
