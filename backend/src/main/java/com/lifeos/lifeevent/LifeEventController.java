package com.lifeos.lifeevent;

import com.lifeos.common.PagedResponse;
import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Comparator;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/life-events")
public class LifeEventController {
    private final LifeEventService lifeEventService;
    private final TaskService taskService;

    public LifeEventController(LifeEventService lifeEventService, TaskService taskService) {
        this.lifeEventService = lifeEventService;
        this.taskService = taskService;
    }

    @GetMapping
    public ResponseEntity<List<LifeEventDtos.LifeEventView>> list(@RequestParam(required = false) String category) {
        return ResponseEntity.ok(lifeEventService.list(SecurityUtils.currentUserId(), category));
    }

    @GetMapping("/paged")
    public ResponseEntity<PagedResponse<LifeEventDtos.LifeEventView>> listPaged(
            @RequestParam(required = false) String category,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "desc") String direction
    ) {
        List<LifeEventDtos.LifeEventView> all = lifeEventService.list(SecurityUtils.currentUserId(), category).stream()
                .filter(e -> status == null || status.isBlank() || e.status().equalsIgnoreCase(status))
                .filter(e -> search == null || search.isBlank()
                        || e.title().toLowerCase().contains(search.toLowerCase()))
                .sorted("asc".equalsIgnoreCase(direction)
                        ? Comparator.comparing(LifeEventDtos.LifeEventView::createdAt)
                        : Comparator.comparing(LifeEventDtos.LifeEventView::createdAt).reversed())
                .toList();
        return ResponseEntity.ok(PagedResponse.ofList(all, page, size));
    }

    @GetMapping("/{id}")
    public ResponseEntity<LifeEventDtos.LifeEventView> get(@PathVariable UUID id) {
        return ResponseEntity.ok(lifeEventService.get(SecurityUtils.currentUserId(), id));
    }

    @PostMapping
    public ResponseEntity<LifeEventDtos.LifeEventView> create(@Valid @RequestBody LifeEventDtos.CreateLifeEventRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(lifeEventService.create(SecurityUtils.currentUserId(), req));
    }

    @PutMapping("/{id}")
    public ResponseEntity<LifeEventDtos.LifeEventView> update(
            @PathVariable UUID id,
            @Valid @RequestBody LifeEventDtos.UpdateLifeEventRequest req
    ) {
        return ResponseEntity.ok(lifeEventService.update(SecurityUtils.currentUserId(), id, req));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        lifeEventService.delete(SecurityUtils.currentUserId(), id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{id}/tasks")
    public ResponseEntity<TaskDtos.TaskView> addTask(
            @PathVariable UUID id,
            @Valid @RequestBody TaskDtos.CreateTaskRequest req
    ) {
        TaskDtos.CreateTaskRequest scoped = new TaskDtos.CreateTaskRequest(
                req.title(),
                req.description(),
                req.priority(),
                req.dueAt(),
                id,
                req.familyGroupId(),
                req.assigneeId(),
                req.aiGenerated()
        );
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(taskService.create(SecurityUtils.currentUserId(), scoped));
    }
}
