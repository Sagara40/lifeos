package com.lifeos.reminder;

import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Service
public class ReminderService {
    private static final Set<String> VALID_RECURRENCES = Set.of("NONE", "DAILY", "WEEKLY", "MONTHLY", "YEARLY");
    private final ReminderRepository reminderRepository;

    public ReminderService(ReminderRepository reminderRepository) {
        this.reminderRepository = reminderRepository;
    }

    public List<ReminderDtos.ReminderView> list(UUID userId) {
        return reminderRepository.findByUserIdOrderByRemindAtAsc(userId).stream()
                .map(ReminderDtos.ReminderView::from)
                .toList();
    }

    @Transactional
    public ReminderDtos.ReminderView create(UUID userId, ReminderDtos.CreateReminderRequest req) {
        String rec = req.recurrence() == null || req.recurrence().isBlank()
                ? "NONE" : req.recurrence().trim().toUpperCase();
        if (!VALID_RECURRENCES.contains(rec)) {
            throw new BadRequestException("Invalid recurrence: " + rec);
        }
        ReminderEntity r = new ReminderEntity();
        r.setId(UUID.randomUUID());
        r.setUserId(userId);
        r.setLifeEventId(req.lifeEventId());
        r.setDocumentId(req.documentId());
        r.setTaskId(req.taskId());
        r.setTitle(req.title().trim());
        r.setNotes(req.notes());
        r.setRemindAt(req.remindAt());
        r.setRecurrence(rec);
        r.setStatus("ACTIVE");
        r.setCreatedAt(Instant.now());
        r.setUpdatedAt(Instant.now());
        return ReminderDtos.ReminderView.from(reminderRepository.save(r));
    }

    @Transactional
    public ReminderDtos.ReminderView update(UUID userId, UUID id, ReminderDtos.UpdateReminderRequest req) {
        ReminderEntity r = requireOwned(userId, id);
        if (req.title() != null && !req.title().isBlank()) r.setTitle(req.title().trim());
        if (req.notes() != null) r.setNotes(req.notes());
        if (req.remindAt() != null) r.setRemindAt(req.remindAt());
        if (req.recurrence() != null && !req.recurrence().isBlank()) {
            String rec = req.recurrence().trim().toUpperCase();
            if (!VALID_RECURRENCES.contains(rec)) {
                throw new BadRequestException("Invalid recurrence: " + rec);
            }
            r.setRecurrence(rec);
        }
        if (req.status() != null && !req.status().isBlank()) r.setStatus(req.status().toUpperCase());
        r.setUpdatedAt(Instant.now());
        return ReminderDtos.ReminderView.from(reminderRepository.save(r));
    }

    @Transactional
    public ReminderDtos.ReminderView snooze(UUID userId, UUID id, int minutes) {
        ReminderEntity r = requireOwned(userId, id);
        int mins = Math.max(5, Math.min(10080, minutes));
        r.setRemindAt(Instant.now().plus(mins, ChronoUnit.MINUTES));
        r.setStatus("ACTIVE");
        r.setUpdatedAt(Instant.now());
        return ReminderDtos.ReminderView.from(reminderRepository.save(r));
    }

    @Transactional
    public void delete(UUID userId, UUID id) {
        ReminderEntity r = requireOwned(userId, id);
        reminderRepository.delete(r);
    }

    private ReminderEntity requireOwned(UUID userId, UUID id) {
        ReminderEntity r = reminderRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Reminder not found"));
        if (!r.getUserId().equals(userId)) {
            throw new ForbiddenException("You do not own this reminder");
        }
        return r;
    }
}
