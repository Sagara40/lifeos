package com.lifeos.user;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.UUID;

@Service
public class UserStreakService {
    private final UserRepository userRepository;
    private final AchievementRepository achievementRepository;

    public UserStreakService(UserRepository userRepository, AchievementRepository achievementRepository) {
        this.userRepository = userRepository;
        this.achievementRepository = achievementRepository;
    }

    @Transactional
    public void recordActivity(UUID userId, int xpDelta) {
        UserEntity user = userRepository.findById(userId).orElse(null);
        if (user == null) return;

        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        LocalDate last = user.getLastActiveDate();
        if (last == null) {
            user.setDailyStreak(1);
        } else if (last.equals(today.minusDays(1))) {
            user.setDailyStreak(user.getDailyStreak() + 1);
        } else if (!last.equals(today)) {
            user.setDailyStreak(1);
        }
        if (user.getDailyStreak() > user.getLongestStreak()) {
            user.setLongestStreak(user.getDailyStreak());
        }
        user.setLastActiveDate(today);
        user.setXpPoints(Math.max(0, user.getXpPoints() + xpDelta));
        user.setUpdatedAt(Instant.now());
        userRepository.save(user);

        if (user.getDailyStreak() >= 3) {
            unlock(userId, "STREAK_3", "3-Day Momentum", "Maintained a 3-day LifeOS streak");
        }
        if (user.getDailyStreak() >= 7) {
            unlock(userId, "STREAK_7", "Week Warrior", "Maintained a 7-day LifeOS streak");
        }
        if (user.getXpPoints() >= 100) {
            unlock(userId, "XP_100", "Life Architect", "Earned 100 XP managing your life");
        }
    }

    @Transactional
    public void unlock(UUID userId, String code, String title, String description) {
        if (achievementRepository.existsByUserIdAndCode(userId, code)) {
            return;
        }
        AchievementEntity a = new AchievementEntity();
        a.setId(UUID.randomUUID());
        a.setUserId(userId);
        a.setCode(code);
        a.setTitle(title);
        a.setDescription(description);
        a.setUnlockedAt(Instant.now());
        achievementRepository.save(a);
    }
}
