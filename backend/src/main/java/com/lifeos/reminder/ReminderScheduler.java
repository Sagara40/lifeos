package com.lifeos.reminder;

import com.lifeos.notification.FcmNotificationService;
import com.lifeos.user.UserRepository;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.ZonedDateTime;
import java.util.List;

@Component
public class ReminderScheduler {
    private final ReminderRepository reminderRepository;
    private final UserRepository userRepository;
    private final FcmNotificationService fcmService;

    public ReminderScheduler(
            ReminderRepository reminderRepository,
            UserRepository userRepository,
            FcmNotificationService fcmService
    ) {
        this.reminderRepository = reminderRepository;
        this.userRepository = userRepository;
        this.fcmService = fcmService;
    }

    @Scheduled(fixedDelay = 60000)
    @Transactional
    public void dispatchDueReminders() {
        Instant now = Instant.now();
        List<ReminderEntity> due = reminderRepository.findByStatusAndRemindAtLessThanEqual("ACTIVE", now);
        for (ReminderEntity r : due) {
            userRepository.findById(r.getUserId()).ifPresent(user ->
                    fcmService.sendPush(user.getFcmToken(), "LifeOS Reminder: " + r.getTitle(),
                            r.getNotes() != null ? r.getNotes() : "Scheduled reminder is due")
            );
            r.setLastNotifiedAt(now);
            ZonedDateTime zdt = r.getRemindAt().atZone(ZoneOffset.UTC);
            switch (r.getRecurrence()) {
                case "DAILY" -> r.setRemindAt(zdt.plusDays(1).toInstant());
                case "WEEKLY" -> r.setRemindAt(zdt.plusWeeks(1).toInstant());
                case "MONTHLY" -> r.setRemindAt(zdt.plusMonths(1).toInstant());
                case "YEARLY" -> r.setRemindAt(zdt.plusYears(1).toInstant());
                default -> r.setStatus("COMPLETED");
            }
            r.setUpdatedAt(now);
            reminderRepository.save(r);
        }
    }
}
