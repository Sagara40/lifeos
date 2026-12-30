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
@RequestMapping("/api/v1/tasks")
public class TaskController {
    private final TaskService taskService;

    public TaskController(TaskService taskService) {
        this.taskService = taskService;
    }

    @GetMapping
    public ResponseEntity<List<TaskDtos.TaskView>> list(@RequestParam(required = false) String status) {
        return ResponseEntity.ok(taskService.list(SecurityUtils.currentUserId(), status));
    }

    @GetMapping("/paged")
    public ResponseEntity<PagedResponse<TaskDtos.TaskView>> listPaged(
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String priority,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "desc") String direction
    ) {
        List<TaskDtos.TaskView> all = taskService.list(SecurityUtils.currentUserId(), status).stream()
                .filter(t -> priority == null || priority.isBlank() || t.priority().equalsIgnoreCase(priority))
                .filter(t -> search == null || search.isBlank()
                        || t.title().toLowerCase().contains(search.toLowerCase()))
                .sorted("asc".equalsIgnoreCase(direction)
                        ? Comparator.comparing(TaskDtos.TaskView::createdAt)
                        : Comparator.comparing(TaskDtos.TaskView::createdAt).reversed())
                .toList();
        return ResponseEntity.ok(PagedResponse.ofList(all, page, size));
    }

    @PostMapping
    public ResponseEntity<TaskDtos.TaskView> create(@Valid @RequestBody TaskDtos.CreateTaskRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(taskService.create(SecurityUtils.currentUserId(), req));
    }

    @PatchMapping("/{id}")
    public ResponseEntity<TaskDtos.TaskView> update(
            @PathVariable UUID id,
            @Valid @RequestBody TaskDtos.UpdateTaskRequest req
    ) {
        return ResponseEntity.ok(taskService.update(SecurityUtils.currentUserId(), id, req));
    }

    @PatchMapping("/{id}/toggle")
    public ResponseEntity<TaskDtos.TaskView> toggle(@PathVariable UUID id) {
        return ResponseEntity.ok(taskService.toggle(SecurityUtils.currentUserId(), id));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        taskService.delete(SecurityUtils.currentUserId(), id);
        return ResponseEntity.noContent().build();
    }
}
