package com.lifeos.config;

import com.lifeos.family.FamilyDtos;
import com.lifeos.family.FamilyService;
import com.lifeos.goal.GoalDtos;
import com.lifeos.goal.GoalService;
import com.lifeos.lifeevent.LifeEventDtos;
import com.lifeos.lifeevent.LifeEventService;
import com.lifeos.lifeevent.TaskDtos;
import com.lifeos.lifeevent.TaskService;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.reminder.ReminderService;
import com.lifeos.user.AuthDtos;
import com.lifeos.user.AuthService;
import com.lifeos.user.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

@Component
public class DevSeedRunner implements CommandLineRunner {
    private static final Logger log = LoggerFactory.getLogger(DevSeedRunner.class);

    private final boolean seedEnabled;
    private final UserRepository userRepository;
    private final AuthService authService;
    private final LifeEventService lifeEventService;
    private final TaskService taskService;
    private final GoalService goalService;
    private final ReminderService reminderService;
    private final FamilyService familyService;

    public DevSeedRunner(
            @Value("${lifeos.seed.enabled:true}") boolean seedEnabled,
            UserRepository userRepository,
            AuthService authService,
            LifeEventService lifeEventService,
            TaskService taskService,
            GoalService goalService,
            ReminderService reminderService,
            FamilyService familyService
    ) {
        this.seedEnabled = seedEnabled;
        this.userRepository = userRepository;
        this.authService = authService;
        this.lifeEventService = lifeEventService;
        this.taskService = taskService;
        this.goalService = goalService;
        this.reminderService = reminderService;
        this.familyService = familyService;
    }

    @Override
    public void run(String... args) {
        if (!seedEnabled || userRepository.existsByEmailIgnoreCase("demo@lifeos.app")) {
            return;
        }
        try {
            AuthDtos.AuthResponse auth = authService.register(
                    new AuthDtos.RegisterRequest("demo@lifeos.app", "LifeOsDemo123!", "Aarav Mehta")
            );
            UUID userId = auth.user().id();

            var careerEvent = lifeEventService.create(userId, new LifeEventDtos.CreateLifeEventRequest(
                    "Senior Engineer Onboarding at NovaTech",
                    "Complete KYC, benefits enrollment, and 90-day career goals.",
                    "CAREER",
                    "IN_PROGRESS",
                    Instant.now(),
                    Instant.now().plus(14, ChronoUnit.DAYS),
                    null
            ));
            taskService.create(userId, new TaskDtos.CreateTaskRequest(
                    "Upload signed offer letter to Vault", "Keep KYC & employment docs handy",
                    "URGENT", Instant.now().plus(1, ChronoUnit.DAYS), careerEvent.id(), null, null, true
            ));
            taskService.create(userId, new TaskDtos.CreateTaskRequest(
                    "Enroll in corporate health insurance", "Select family floater plan",
                    "HIGH", Instant.now().plus(3, ChronoUnit.DAYS), careerEvent.id(), null, null, true
            ));

            var travelEvent = lifeEventService.create(userId, new LifeEventDtos.CreateLifeEventRequest(
                    "Tokyo & Kyoto Autumn Trip",
                    "Flights, JR Pass, hotel bookings & travel insurance.",
                    "TRAVEL",
                    "PLANNED",
                    Instant.now().plus(30, ChronoUnit.DAYS),
                    Instant.now().plus(40, ChronoUnit.DAYS),
                    null
            ));
            taskService.create(userId, new TaskDtos.CreateTaskRequest(
                    "Verify passport validity (6+ months)", "Check expiry in Vault",
                    "URGENT", Instant.now().plus(2, ChronoUnit.DAYS), travelEvent.id(), null, null, false
            ));

            goalService.create(userId, new GoalDtos.CreateGoalRequest(
                    "Emergency Fund Reserve", "Build 6 months of living expenses",
                    "FINANCE", 100.0, 65.0, "%", LocalDate.now().plusMonths(6)
            ));
            goalService.create(userId, new GoalDtos.CreateGoalRequest(
                    "10K Morning Run Training", "Consistent weekly running mileage",
                    "HEALTH", 100.0, 40.0, "km", LocalDate.now().plusMonths(2)
            ));

            reminderService.create(userId, new ReminderDtos.CreateReminderRequest(
                    "Weekly Money & Budget Review", "Check SIPs, expenses & upcoming bills",
                    Instant.now().plus(2, ChronoUnit.DAYS), "WEEKLY", null, null, null
            ));

            familyService.createGroup(userId, new FamilyDtos.CreateGroupRequest("Mehta Household"));
            log.info("Seeded LifeOS development demo user (demo@lifeos.app)");
        } catch (Exception ex) {
            log.warn("DevSeedRunner skipped: {}", ex.getMessage());
        }
    }
}
