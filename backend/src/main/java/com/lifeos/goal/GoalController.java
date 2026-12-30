package com.lifeos.goal;

import com.lifeos.common.PagedResponse;
import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/goals")
public class GoalController {
    private final GoalService goalService;

    public GoalController(GoalService goalService) {
        this.goalService = goalService;
    }

    @GetMapping
    public ResponseEntity<PagedResponse<GoalDtos.GoalView>> list(
            @RequestParam(required = false) String category,
            @RequestParam(required = false) String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "createdAt") String sortBy,
            @RequestParam(defaultValue = "desc") String direction
    ) {
        return ResponseEntity.ok(goalService.list(
                SecurityUtils.currentUserId(), category, status, page, size, sortBy, direction
        ));
    }

    @GetMapping("/{id}")
    public ResponseEntity<GoalDtos.GoalView> get(@PathVariable UUID id) {
        return ResponseEntity.ok(goalService.get(SecurityUtils.currentUserId(), id));
    }

    @PostMapping
    public ResponseEntity<GoalDtos.GoalView> create(@Valid @RequestBody GoalDtos.CreateGoalRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(goalService.create(SecurityUtils.currentUserId(), req));
    }

    @PutMapping("/{id}")
    public ResponseEntity<GoalDtos.GoalView> update(
            @PathVariable UUID id,
            @Valid @RequestBody GoalDtos.UpdateGoalRequest req
    ) {
        return ResponseEntity.ok(goalService.update(SecurityUtils.currentUserId(), id, req));
    }

    @PatchMapping("/{id}/progress")
    public ResponseEntity<GoalDtos.GoalView> updateProgress(
            @PathVariable UUID id,
            @RequestBody GoalDtos.ProgressRequest req
    ) {
        return ResponseEntity.ok(goalService.updateProgress(SecurityUtils.currentUserId(), id, req));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        goalService.delete(SecurityUtils.currentUserId(), id);
        return ResponseEntity.noContent().build();
    }
}
