package com.lifeos.reminder;

import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/reminders")
public class ReminderController {
    private final ReminderService reminderService;

    public ReminderController(ReminderService reminderService) {
        this.reminderService = reminderService;
    }

    @GetMapping
    public ResponseEntity<List<ReminderDtos.ReminderView>> list() {
        return ResponseEntity.ok(reminderService.list(SecurityUtils.currentUserId()));
    }

    @PostMapping
    public ResponseEntity<ReminderDtos.ReminderView> create(@Valid @RequestBody ReminderDtos.CreateReminderRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(reminderService.create(SecurityUtils.currentUserId(), req));
    }

    @PatchMapping("/{id}")
    public ResponseEntity<ReminderDtos.ReminderView> update(
            @PathVariable UUID id,
            @Valid @RequestBody ReminderDtos.UpdateReminderRequest req
    ) {
        return ResponseEntity.ok(reminderService.update(SecurityUtils.currentUserId(), id, req));
    }

    @PostMapping("/{id}/snooze")
    public ResponseEntity<ReminderDtos.ReminderView> snooze(
            @PathVariable UUID id,
            @RequestBody(required = false) ReminderDtos.SnoozeRequest req
    ) {
        int mins = req != null && req.minutes() > 0 ? req.minutes() : 60;
        return ResponseEntity.ok(reminderService.snooze(SecurityUtils.currentUserId(), id, mins));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        reminderService.delete(SecurityUtils.currentUserId(), id);
        return ResponseEntity.noContent().build();
    }
}
