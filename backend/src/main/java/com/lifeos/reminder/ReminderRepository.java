package com.lifeos.reminder;

import org.springframework.data.jpa.repository.JpaRepository;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface ReminderRepository extends JpaRepository<ReminderEntity, UUID> {
    List<ReminderEntity> findByUserIdOrderByRemindAtAsc(UUID userId);
    List<ReminderEntity> findByStatusAndRemindAtLessThanEqual(String status, Instant now);
}
