package com.lifeos.ai;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.goal.GoalEntity;
import com.lifeos.goal.GoalRepository;
import com.lifeos.lifeevent.*;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.reminder.ReminderEntity;
import com.lifeos.reminder.ReminderRepository;
import com.lifeos.reminder.ReminderService;
import com.lifeos.user.UserStreakService;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class AiAssistantService {
    private static final Pattern DATE_PATTERN = Pattern.compile("\\b(20\\d{2}-\\d{2}-\\d{2})\\b");

    private final AiActionProposalRepository proposalRepository;
    private final AiChatMessageRepository chatMessageRepository;
    private final AiRateLimiter rateLimiter;
    private final PromptSafetyGuard safetyGuard;
    private final LlmProvider llmProvider;
    private final ObjectMapper objectMapper;
    private final LifeEventService lifeEventService;
    private final TaskService taskService;
    private final ReminderService reminderService;
    private final TaskRepository taskRepository;
    private final LifeEventRepository lifeEventRepository;
    private final ReminderRepository reminderRepository;
    private final GoalRepository goalRepository;
    private final UserStreakService streakService;

    public AiAssistantService(
            AiActionProposalRepository proposalRepository,
            AiChatMessageRepository chatMessageRepository,
            AiRateLimiter rateLimiter,
            PromptSafetyGuard safetyGuard,
            LlmProvider llmProvider,
            ObjectMapper objectMapper,
            LifeEventService lifeEventService,
            TaskService taskService,
            ReminderService reminderService,
            TaskRepository taskRepository,
            LifeEventRepository lifeEventRepository,
            ReminderRepository reminderRepository,
            GoalRepository goalRepository,
            UserStreakService streakService
    ) {
        this.proposalRepository = proposalRepository;
        this.chatMessageRepository = chatMessageRepository;
        this.rateLimiter = rateLimiter;
        this.safetyGuard = safetyGuard;
        this.llmProvider = llmProvider;
        this.objectMapper = objectMapper;
        this.lifeEventService = lifeEventService;
        this.taskService = taskService;
        this.reminderService = reminderService;
        this.taskRepository = taskRepository;
        this.lifeEventRepository = lifeEventRepository;
        this.reminderRepository = reminderRepository;
        this.goalRepository = goalRepository;
        this.streakService = streakService;
    }

    public AiDtos.AiStatusView getStatus() {
        return new AiDtos.AiStatusView(
                llmProvider.providerName(),
                llmProvider.modelName(),
                llmProvider.isConfigured()
        );
    }

    public List<AiDtos.ChatMessageView> chatHistory(UUID userId) {
        return chatMessageRepository.findTop30ByUserIdOrderByCreatedAtDesc(userId).stream()
                .sorted(Comparator.comparing(AiChatMessageEntity::getCreatedAt))
                .map(m -> new AiDtos.ChatMessageView(
                        m.getId(), m.getConversationId(), m.getRole(), m.getContent(), m.getProposalId(), m.getCreatedAt()
                ))
                .toList();
    }

    @Transactional
    public AiDtos.ProposalView chat(UUID userId, AiDtos.ChatRequest req) {
        rateLimiter.checkQuota(userId);
        String msg = safetyGuard.sanitizeUserPrompt(req.message());
        UUID convId = req.conversationId() != null ? req.conversationId() : UUID.randomUUID();
        long start = System.currentTimeMillis();

        saveMessage(userId, convId, "USER", msg, null);

        String lower = msg.toLowerCase();
        String actionType;
        AiDtos.ProposalPayload payload;
        String assistantMessage;
        boolean usedExternalLlm = false;

        if (lower.contains("remind") || lower.contains("alert") || lower.contains("every ")) {
            actionType = "CREATE_REMINDER";
            String recurrence = lower.contains("daily") || lower.contains("every day") ? "DAILY"
                    : lower.contains("weekly") || lower.contains("every week") || lower.contains("monday") ? "WEEKLY"
                    : lower.contains("monthly") || lower.contains("every month") || lower.contains("5th") || lower.contains("1st") ? "MONTHLY"
                    : lower.contains("yearly") || lower.contains("every year") ? "YEARLY"
                    : "NONE";
            payload = new AiDtos.ProposalPayload(
                    null, null, null, null, List.of(),
                    cleanTitle(msg, 120),
                    Instant.now().plus(1, ChronoUnit.DAYS),
                    recurrence
            );
            assistantMessage = "I prepared a smart reminder (" + recurrence + "). Review and confirm to schedule it.";
        } else if (lower.contains("checklist") || lower.contains("plan") || lower.contains("joining")
                || lower.contains("travel") || lower.contains("trip") || lower.contains("insurance")
                || lower.contains("moving") || lower.contains("car") || lower.contains("vehicle")
                || lower.contains("exam") || lower.contains("education")) {
            actionType = "CREATE_LIFE_EVENT_WITH_TASKS";
            payload = buildChecklistPayload(msg, null, null);
            usedExternalLlm = llmProvider.isConfigured();
            assistantMessage = "I generated a structured " + payload.category().toLowerCase() + " checklist with "
                    + payload.tasks().size() + " steps. You can edit or confirm to save it to your LifeOS.";
        } else if (lower.contains("task") && (lower.contains("add") || lower.contains("create") || lower.contains("tomorrow"))) {
            actionType = "CREATE_TASKS";
            payload = new AiDtos.ProposalPayload(
                    null, "PERSONAL", null, null,
                    List.of(new AiDtos.ProposedTask(cleanTitle(msg, 140), "HIGH", "Created via LifeOS AI Assistant")),
                    null, null, null
            );
            assistantMessage = "I prepared a task action from your request. Confirm to save it.";
        } else {
            actionType = "SUGGESTION_ONLY";
            String userContext = buildAuthorizedUserContext(userId);
            String systemPrompt = "You are LifeOS, a concise personal life management assistant. "
                    + "Answer strictly using the authenticated user's authorized context below. Never invent private data.\n"
                    + userContext;
            Optional<String> llmReply = llmProvider.complete(systemPrompt, "<user_input>" + msg + "</user_input>");
            usedExternalLlm = llmReply.isPresent();
            assistantMessage = llmReply.orElseGet(() -> buildContextualFallbackAnswer(userId, lower));
            payload = new AiDtos.ProposalPayload(null, null, null, null, List.of(), null, null, null);
        }

        AiDtos.ProposalView view = saveProposal(userId, convId, msg, assistantMessage, actionType, payload);
        saveMessage(userId, convId, "ASSISTANT", assistantMessage, view.id());
        rateLimiter.recordUsage(
                userId,
                usedExternalLlm ? llmProvider.providerName() : "lifeos-rules",
                usedExternalLlm ? llmProvider.modelName() : "deterministic-v1",
                actionType,
                Math.max(20, msg.length() / 4 + assistantMessage.length() / 4),
                System.currentTimeMillis() - start,
                true
        );
        return view;
    }

    @Transactional
    public AiDtos.ProposalView generateChecklist(UUID userId, AiDtos.ChecklistRequest req) {
        rateLimiter.checkQuota(userId);
        String scenario = safetyGuard.sanitizeUserPrompt(req.scenario());
        long start = System.currentTimeMillis();
        AiDtos.ProposalPayload payload = buildChecklistPayload(scenario, req.category(), req.targetDate());
        String msg = "I created a tailored " + payload.category().toLowerCase() + " checklist for \""
                + payload.eventTitle() + "\" with " + payload.tasks().size()
                + " tasks. Edit or confirm to add this life event and checklist.";
        AiDtos.ProposalView view = saveProposal(userId, UUID.randomUUID(), scenario, msg, "CREATE_LIFE_EVENT_WITH_TASKS", payload);
        rateLimiter.recordUsage(userId, llmProvider.isConfigured() ? llmProvider.providerName() : "lifeos-rules",
                llmProvider.modelName(), "CHECKLIST", 180, System.currentTimeMillis() - start, true);
        return view;
    }

    @Transactional
    public AiDtos.ProposalView confirmProposal(UUID userId, UUID proposalId, AiDtos.ConfirmProposalRequest confirmReq) {
        AiActionProposalEntity entity = requireOwned(userId, proposalId);
        if (!"PENDING".equals(entity.getStatus())) {
            throw new BadRequestException("Proposal is already " + entity.getStatus());
        }
        AiDtos.ProposalPayload payload = (confirmReq != null && confirmReq.editedPayload() != null)
                ? validateEditedPayload(confirmReq.editedPayload())
                : readPayload(entity.getProposedPayloadJson());

        switch (entity.getActionType()) {
            case "CREATE_LIFE_EVENT_WITH_TASKS" -> {
                if (payload.eventTitle() == null || payload.eventTitle().isBlank()) {
                    throw new BadRequestException("Event title is required");
                }
                var event = lifeEventService.create(userId, new LifeEventDtos.CreateLifeEventRequest(
                        payload.eventTitle().trim(),
                        payload.eventDescription(),
                        payload.category() != null ? payload.category() : "PERSONAL",
                        "IN_PROGRESS",
                        Instant.now(),
                        payload.targetDate(),
                        null
                ));
                if (payload.tasks() != null) {
                    for (AiDtos.ProposedTask pt : payload.tasks()) {
                        if (pt.title() != null && !pt.title().isBlank()) {
                            taskService.create(userId, new TaskDtos.CreateTaskRequest(
                                    pt.title().trim(),
                                    pt.description(),
                                    pt.priority() != null ? pt.priority() : "MEDIUM",
                                    payload.targetDate(),
                                    event.id(),
                                    null,
                                    null,
                                    true
                            ));
                        }
                    }
                }
            }
            case "CREATE_TASKS" -> {
                if (payload.tasks() != null) {
                    for (AiDtos.ProposedTask pt : payload.tasks()) {
                        if (pt.title() != null && !pt.title().isBlank()) {
                            taskService.create(userId, new TaskDtos.CreateTaskRequest(
                                    pt.title().trim(),
                                    pt.description(),
                                    pt.priority() != null ? pt.priority() : "MEDIUM",
                                    null, null, null, null, true
                            ));
                        }
                    }
                }
            }
            case "CREATE_REMINDER" -> reminderService.create(userId, new ReminderDtos.CreateReminderRequest(
                    payload.reminderTitle() != null && !payload.reminderTitle().isBlank()
                            ? payload.reminderTitle().trim() : "AI Reminder",
                    "Created by LifeOS AI Assistant",
                    payload.remindAt() != null ? payload.remindAt() : Instant.now().plus(1, ChronoUnit.DAYS),
                    payload.recurrence() != null ? payload.recurrence() : "NONE",
                    null, null, null
            ));
            default -> { /* SUGGESTION_ONLY */ }
        }

        try {
            entity.setProposedPayloadJson(objectMapper.writeValueAsString(payload));
        } catch (Exception ignored) {}
        entity.setStatus("EXECUTED");
        entity.setExecutedAt(Instant.now());
        proposalRepository.save(entity);
        streakService.recordActivity(userId, 10);
        return toView(entity, payload);
    }

    @Transactional
    public AiDtos.ProposalView rejectProposal(UUID userId, UUID proposalId) {
        AiActionProposalEntity entity = requireOwned(userId, proposalId);
        if (!"PENDING".equals(entity.getStatus())) {
            throw new BadRequestException("Proposal is already " + entity.getStatus());
        }
        entity.setStatus("REJECTED");
        proposalRepository.save(entity);
        return toView(entity, readPayload(entity.getProposedPayloadJson()));
    }

    public List<AiDtos.ProposalView> history(UUID userId) {
        return proposalRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .limit(25)
                .map(e -> toView(e, readPayload(e.getProposedPayloadJson())))
                .toList();
    }

    public AiDtos.DashboardInsightsView getInsights(UUID userId) {
        List<TaskEntity> tasks = taskRepository.findByUserIdOrderByCreatedAtDesc(userId);
        List<ReminderEntity> reminders = reminderRepository.findByUserIdOrderByRemindAtAsc(userId);
        List<GoalEntity> goals = goalRepository.findByUserIdAndStatus(userId, "ACTIVE");

        Instant now = Instant.now();
        Instant nextWeek = now.plus(7, ChronoUnit.DAYS);

        long doneCount = tasks.stream().filter(t -> "DONE".equals(t.getStatus())).count();
        int overdue = (int) tasks.stream()
                .filter(t -> !"DONE".equals(t.getStatus()) && t.getDueAt() != null && t.getDueAt().isBefore(now))
                .count();
        int upcoming = (int) reminders.stream()
                .filter(r -> "ACTIVE".equals(r.getStatus()) && !r.getRemindAt().isAfter(nextWeek))
                .count();
        int unfinishedGoals = goals.size();

        List<String> highlights = new ArrayList<>();
        highlights.add("Completed " + doneCount + " of " + tasks.size() + " tasks in your space.");
        if (overdue > 0) highlights.add(overdue + " overdue task(s) need attention today.");
        if (upcoming > 0) highlights.add(upcoming + " reminder(s) scheduled over the next 7 days.");
        if (unfinishedGoals > 0) highlights.add(unfinishedGoals + " active goal(s) in progress.");

        String summary = "You have completed " + doneCount + " of " + tasks.size()
                + " tasks, with " + overdue + " overdue item(s) and " + unfinishedGoals + " active goal(s).";

        return new AiDtos.DashboardInsightsView(
                summary,
                overdue,
                upcoming,
                unfinishedGoals,
                highlights,
                personalizedSuggestions(userId)
        );
    }

    public List<AiDtos.SuggestionView> personalizedSuggestions(UUID userId) {
        long openTasks = taskRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .filter(t -> !"DONE".equals(t.getStatus())).count();
        List<AiDtos.SuggestionView> list = new ArrayList<>();
        if (openTasks > 3) {
            list.add(new AiDtos.SuggestionView(
                    "Organize tomorrow's priorities",
                    "You have " + openTasks + " open tasks. Let AI structure a focused plan.",
                    "PERSONAL",
                    "Show my upcoming deadlines and organize my tasks for tomorrow"
            ));
        }
        list.add(new AiDtos.SuggestionView(
                "Annual Insurance & Document Audit",
                "Keep policies, IDs, and vehicle papers up to date with automated expiry alerts.",
                "FINANCE",
                "Generate a checklist for renewing vehicle and health insurance"
        ));
        list.add(new AiDtos.SuggestionView(
                "Upcoming Travel Readiness",
                "Generate passport, booking, and packing checklists in one tap.",
                "TRAVEL",
                "Create a travel preparation checklist for an upcoming trip"
        ));
        return list;
    }

    public AiDtos.DocumentIntelligenceView analyzeDocument(UUID userId, String title, String category, String extractedText) {
        rateLimiter.checkQuota(userId);
        long start = System.currentTimeMillis();
        String safeText = extractedText == null ? "" : extractedText.substring(0, Math.min(extractedText.length(), 4000));

        List<String> dates = new ArrayList<>();
        Matcher m = DATE_PATTERN.matcher(safeText);
        while (m.find() && dates.size() < 5) {
            dates.add(m.group(1));
        }
        String detectedExpiry = dates.isEmpty() ? null : dates.get(dates.size() - 1);

        String summary;
        if (llmProvider.isConfigured() && !safeText.isBlank()) {
            Optional<String> llm = llmProvider.complete(
                    "Summarize this personal document in 2-3 concise sentences highlighting key dates, policy numbers, and action items.",
                    "Title: " + title + "\nCategory: " + category + "\nContent:\n" + safeText
            );
            summary = llm.orElseGet(() -> defaultDocSummary(title, category, safeText, detectedExpiry));
        } else {
            summary = defaultDocSummary(title, category, safeText, detectedExpiry);
        }

        rateLimiter.recordUsage(userId, llmProvider.isConfigured() ? llmProvider.providerName() : "lifeos-rules",
                llmProvider.modelName(), "DOCUMENT_SUMMARY", 120, System.currentTimeMillis() - start, true);

        String suggestedReminder = detectedExpiry != null
                ? "Renew " + title + " before " + detectedExpiry
                : "Review " + title + " annually";

        return new AiDtos.DocumentIntelligenceView(
                summary,
                category,
                detectedExpiry,
                dates,
                suggestedReminder
        );
    }

    private String defaultDocSummary(String title, String category, String text, String detectedExpiry) {
        return "Summary for " + title + " (" + category + "): Stored securely in LifeOS Vault. "
                + (detectedExpiry != null ? "Detected key date/expiry: " + detectedExpiry + ". " : "")
                + (!text.isBlank() ? "Extracted " + text.length() + " characters of readable text."
                : "Binary/scanned document stored; attach an expiry date for renewal alerts.");
    }

    private String buildAuthorizedUserContext(UUID userId) {
        List<TaskEntity> openTasks = taskRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .filter(t -> !"DONE".equals(t.getStatus())).limit(8).toList();
        List<LifeEventEntity> events = lifeEventRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .limit(5).toList();
        List<ReminderEntity> reminders = reminderRepository.findByUserIdOrderByRemindAtAsc(userId).stream()
                .filter(r -> "ACTIVE".equals(r.getStatus())).limit(5).toList();
        return "Authorized User Data:\n"
                + "- Open Tasks (" + openTasks.size() + "): " + openTasks.stream().map(TaskEntity::getTitle).toList() + "\n"
                + "- Life Events (" + events.size() + "): " + events.stream().map(LifeEventEntity::getTitle).toList() + "\n"
                + "- Active Reminders (" + reminders.size() + "): " + reminders.stream().map(ReminderEntity::getTitle).toList();
    }

    private String buildContextualFallbackAnswer(UUID userId, String lower) {
        List<TaskEntity> openTasks = taskRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .filter(t -> !"DONE".equals(t.getStatus())).limit(5).toList();
        List<ReminderEntity> reminders = reminderRepository.findByUserIdOrderByRemindAtAsc(userId).stream()
                .filter(r -> "ACTIVE".equals(r.getStatus())).limit(5).toList();

        if (lower.contains("deadline") || lower.contains("upcoming") || lower.contains("tomorrow")) {
            if (openTasks.isEmpty() && reminders.isEmpty()) {
                return "You have no pending tasks or active reminders right now. Try creating a checklist or reminder!";
            }
            StringBuilder sb = new StringBuilder("Here are your upcoming responsibilities:\n");
            for (TaskEntity t : openTasks) {
                sb.append("• Task: ").append(t.getTitle()).append(" [").append(t.getPriority()).append("]\n");
            }
            for (ReminderEntity r : reminders) {
                sb.append("• Reminder: ").append(r.getTitle()).append(" (").append(r.getRecurrence()).append(")\n");
            }
            return sb.toString().trim();
        }
        return "I can organize your tasks, answer questions about your upcoming deadlines, generate checklists (e.g. 'Create a checklist for joining a new company'), or schedule reminders (e.g. 'Remind me to pay rent on the 5th').";
    }

    private AiDtos.ProposalPayload buildChecklistPayload(String scenario, String explicitCategory, Instant targetDate) {
        String lower = scenario.toLowerCase();
        String category = explicitCategory != null && !explicitCategory.isBlank() ? explicitCategory.toUpperCase()
                : lower.contains("company") || lower.contains("job") || lower.contains("career") ? "CAREER"
                : lower.contains("travel") || lower.contains("trip") || lower.contains("flight") ? "TRAVEL"
                : lower.contains("insurance") || lower.contains("tax") || lower.contains("bank") || lower.contains("financ") ? "FINANCE"
                : lower.contains("car") || lower.contains("vehicle") ? "VEHICLE"
                : lower.contains("home") || lower.contains("house") || lower.contains("move") ? "HOME"
                : lower.contains("study") || lower.contains("degree") || lower.contains("exam") || lower.contains("course") ? "EDUCATION"
                : "PERSONAL";

        if (llmProvider.isConfigured()) {
            Optional<String> jsonOpt = llmProvider.complete(
                    "Return ONLY valid JSON with fields: eventTitle (string), eventDescription (string), tasks (array of {title, priority, description} where priority is LOW|MEDIUM|HIGH|URGENT).",
                    "Create a practical 5-step checklist for: <user_input>" + scenario + "</user_input>"
            );
            if (jsonOpt.isPresent()) {
                try {
                    String raw = jsonOpt.get().replaceAll("```json", "").replaceAll("```", "").trim();
                    AiDtos.ProposalPayload parsed = objectMapper.readValue(raw, AiDtos.ProposalPayload.class);
                    if (parsed.tasks() != null && !parsed.tasks().isEmpty()) {
                        return new AiDtos.ProposalPayload(
                                parsed.eventTitle() != null ? parsed.eventTitle() : cleanTitle(scenario, 80),
                                category,
                                parsed.eventDescription(),
                                targetDate,
                                parsed.tasks(),
                                null, null, null
                        );
                    }
                } catch (Exception ignored) {}
            }
        }

        List<AiDtos.ProposedTask> tasks = switch (category) {
            case "CAREER" -> List.of(
                    new AiDtos.ProposedTask("Upload signed offer letter & IDs to Vault", "URGENT", "Keep employment & KYC docs ready"),
                    new AiDtos.ProposedTask("Complete background verification & tax forms", "HIGH", "Submit KYC & bank details"),
                    new AiDtos.ProposedTask("Set up payroll, benefits & health insurance", "HIGH", "Enroll before deadline"),
                    new AiDtos.ProposedTask("Configure laptop, email & 1:1 onboarding calls", "MEDIUM", "Meet manager and team"),
                    new AiDtos.ProposedTask("Set 30-60-90 day career goals", "MEDIUM", "Align expectations early")
            );
            case "TRAVEL" -> List.of(
                    new AiDtos.ProposedTask("Verify passport validity (6+ months) & visa", "URGENT", "Upload copies to LifeOS Vault"),
                    new AiDtos.ProposedTask("Book flights, accommodation & travel insurance", "HIGH", "Save confirmations"),
                    new AiDtos.ProposedTask("Notify bank & enable international roaming", "MEDIUM", "Avoid card blocks abroad"),
                    new AiDtos.ProposedTask("Pack essentials, adapters & medications", "MEDIUM", "Prepare 48h before departure"),
                    new AiDtos.ProposedTask("Check-in online & download offline maps", "HIGH", "24h before flight")
            );
            case "EDUCATION" -> List.of(
                    new AiDtos.ProposedTask("Download exam syllabus & schedule study blocks", "URGENT", "Break topics by week"),
                    new AiDtos.ProposedTask("Upload admit card & ID proof to Vault", "HIGH", "Keep exam documents ready"),
                    new AiDtos.ProposedTask("Complete 3 timed mock tests", "HIGH", "Review weak areas"),
                    new AiDtos.ProposedTask("Verify exam center & travel timing", "MEDIUM", "Plan arrival 45 mins early")
            );
            case "FINANCE" -> List.of(
                    new AiDtos.ProposedTask("Review current policy/coverage & premium", "HIGH", "Compare renewal quotes"),
                    new AiDtos.ProposedTask("Upload existing policy PDF to Document Vault", "MEDIUM", "Keep claim info accessible"),
                    new AiDtos.ProposedTask("Update beneficiary & nominee details", "HIGH", "Verify family records"),
                    new AiDtos.ProposedTask("Complete renewal payment before grace period", "URGENT", "Avoid lapse"),
                    new AiDtos.ProposedTask("Set annual renewal reminder for next year", "LOW", "Automate future tracking")
            );
            case "VEHICLE" -> List.of(
                    new AiDtos.ProposedTask("Check registration, insurance & PUC certificate", "URGENT", "Verify expiry dates in Vault"),
                    new AiDtos.ProposedTask("Schedule routine service & tire/brake inspection", "HIGH", "Keep maintenance log"),
                    new AiDtos.ProposedTask("Store roadside assistance & policy numbers", "MEDIUM", "Quick access in emergencies")
            );
            default -> List.of(
                    new AiDtos.ProposedTask("Define milestone & target completion date", "HIGH", "Clarify scope and timeline"),
                    new AiDtos.ProposedTask("Gather required documents in LifeOS Vault", "MEDIUM", "Centralize paperwork"),
                    new AiDtos.ProposedTask("Schedule key deadline reminders", "MEDIUM", "Stay ahead of due dates"),
                    new AiDtos.ProposedTask("Review progress & share updates with family", "LOW", "Keep everyone aligned")
            );
        };

        return new AiDtos.ProposalPayload(
                cleanTitle(scenario, 100),
                category,
                "AI-structured plan for: " + scenario,
                targetDate,
                tasks,
                null, null, null
        );
    }

    private AiDtos.ProposalPayload validateEditedPayload(AiDtos.ProposalPayload p) {
        if (p.tasks() != null && p.tasks().size() > 25) {
            throw new BadRequestException("Checklist cannot exceed 25 tasks");
        }
        return p;
    }

    private void saveMessage(UUID userId, UUID convId, String role, String content, UUID proposalId) {
        AiChatMessageEntity m = new AiChatMessageEntity();
        m.setId(UUID.randomUUID());
        m.setUserId(userId);
        m.setConversationId(convId);
        m.setRole(role);
        m.setContent(content);
        m.setProposalId(proposalId);
        m.setCreatedAt(Instant.now());
        chatMessageRepository.save(m);
    }

    private AiDtos.ProposalView saveProposal(
            UUID userId, UUID convId, String prompt, String assistantMessage,
            String actionType, AiDtos.ProposalPayload payload
    ) {
        try {
            AiActionProposalEntity entity = new AiActionProposalEntity();
            entity.setId(UUID.randomUUID());
            entity.setUserId(userId);
            entity.setConversationId(convId);
            entity.setPrompt(prompt);
            entity.setAssistantMessage(assistantMessage);
            entity.setActionType(actionType);
            entity.setProposedPayloadJson(objectMapper.writeValueAsString(payload));
            entity.setStatus("SUGGESTION_ONLY".equals(actionType) ? "EXECUTED" : "PENDING");
            entity.setCreatedAt(Instant.now());
            proposalRepository.save(entity);
            return toView(entity, payload);
        } catch (Exception ex) {
            throw new IllegalStateException("Failed to serialize AI proposal", ex);
        }
    }

    private AiActionProposalEntity requireOwned(UUID userId, UUID id) {
        AiActionProposalEntity e = proposalRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("AI proposal not found"));
        if (!e.getUserId().equals(userId)) {
            throw new ForbiddenException("You do not own this AI proposal");
        }
        return e;
    }

    private AiDtos.ProposalPayload readPayload(String json) {
        try {
            return objectMapper.readValue(json, AiDtos.ProposalPayload.class);
        } catch (Exception ex) {
            return new AiDtos.ProposalPayload(null, null, null, null, List.of(), null, null, null);
        }
    }

    private AiDtos.ProposalView toView(AiActionProposalEntity e, AiDtos.ProposalPayload payload) {
        return new AiDtos.ProposalView(
                e.getId(),
                e.getConversationId(),
                e.getAssistantMessage(),
                e.getActionType(),
                payload,
                e.getStatus(),
                "PENDING".equals(e.getStatus()),
                e.getCreatedAt(),
                e.getExecutedAt()
        );
    }

    private String cleanTitle(String raw, int max) {
        String s = raw.replaceAll("\\s+", " ").trim();
        return s.length() <= max ? s : s.substring(0, max - 3) + "...";
    }
}
