package com.lifeos.ai;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.lifeevent.LifeEventDtos;
import com.lifeos.lifeevent.LifeEventService;
import com.lifeos.lifeevent.TaskDtos;
import com.lifeos.lifeevent.TaskRepository;
import com.lifeos.lifeevent.TaskService;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.reminder.ReminderService;
import com.lifeos.user.UserStreakService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;

@Service
public class AiAssistantService {
    private final AiActionProposalRepository proposalRepository;
    private final LlmClient llmClient;
    private final ObjectMapper objectMapper;
    private final LifeEventService lifeEventService;
    private final TaskService taskService;
    private final ReminderService reminderService;
    private final TaskRepository taskRepository;
    private final UserStreakService streakService;

    public AiAssistantService(
            AiActionProposalRepository proposalRepository,
            LlmClient llmClient,
            ObjectMapper objectMapper,
            LifeEventService lifeEventService,
            TaskService taskService,
            ReminderService reminderService,
            TaskRepository taskRepository,
            UserStreakService streakService
    ) {
        this.proposalRepository = proposalRepository;
        this.llmClient = llmClient;
        this.objectMapper = objectMapper;
        this.lifeEventService = lifeEventService;
        this.taskService = taskService;
        this.reminderService = reminderService;
        this.taskRepository = taskRepository;
        this.streakService = streakService;
    }

    @Transactional
    public AiDtos.ProposalView chat(UUID userId, AiDtos.ChatRequest req) {
        UUID convId = req.conversationId() != null ? req.conversationId() : UUID.randomUUID();
        String msg = req.message().trim();
        String lower = msg.toLowerCase();

        String actionType;
        AiDtos.ProposalPayload payload;
        String assistantMessage;

        if (lower.contains("remind") || lower.contains("alert") || lower.contains("every ")) {
            actionType = "CREATE_REMINDER";
            String recurrence = lower.contains("daily") || lower.contains("every day") ? "DAILY"
                    : lower.contains("weekly") || lower.contains("every week") || lower.contains("monday") ? "WEEKLY"
                    : lower.contains("monthly") || lower.contains("every month") ? "MONTHLY"
                    : lower.contains("yearly") || lower.contains("every year") ? "YEARLY"
                    : "NONE";
            payload = new AiDtos.ProposalPayload(
                    null, null, null, null, List.of(),
                    cleanTitle(msg, 120),
                    Instant.now().plus(1, ChronoUnit.DAYS),
                    recurrence
            );
            assistantMessage = "I prepared a smart reminder for you. Please confirm to schedule it.";
        } else if (lower.contains("checklist") || lower.contains("plan") || lower.contains("joining")
                || lower.contains("travel") || lower.contains("trip") || lower.contains("insurance")
                || lower.contains("moving") || lower.contains("car") || lower.contains("vehicle")) {
            actionType = "CREATE_LIFE_EVENT_WITH_TASKS";
            payload = buildChecklistPayload(msg, null, null);
            assistantMessage = "I generated a structured life-event plan with " + payload.tasks().size()
                    + " actionable steps. Review and confirm to add it to your LifeOS.";
        } else if (lower.contains("task") || lower.contains("todo") || lower.contains("add ") || lower.contains("create ")) {
            actionType = "CREATE_TASKS";
            payload = new AiDtos.ProposalPayload(
                    null, "PERSONAL", null, null,
                    List.of(new AiDtos.ProposedTask(cleanTitle(msg, 140), "HIGH", "Created via LifeOS AI Assistant")),
                    null, null, null
            );
            assistantMessage = "I prepared a new task from your request. Confirm to save it.";
        } else {
            actionType = "SUGGESTION_ONLY";
            String llmReply = llmClient.complete(
                    "You are LifeOS, a concise personal life management assistant. Give helpful, practical advice.",
                    msg
            ).orElse("I can help you organize life events, generate checklists (e.g., 'Plan my trip to Japan' or 'Joining a new company checklist'), schedule recurring reminders, or summarize vault documents.");
            payload = new AiDtos.ProposalPayload(null, null, null, null, List.of(), null, null, null);
            assistantMessage = llmReply;
        }

        return saveProposal(userId, convId, msg, assistantMessage, actionType, payload);
    }

    @Transactional
    public AiDtos.ProposalView generateChecklist(UUID userId, AiDtos.ChecklistRequest req) {
        AiDtos.ProposalPayload payload = buildChecklistPayload(req.scenario(), req.category(), req.targetDate());
        String msg = "I created a tailored " + payload.category().toLowerCase() + " checklist for \""
                + payload.eventTitle() + "\" with " + payload.tasks().size()
                + " tasks. Confirm to add this life event and checklist.";
        return saveProposal(userId, UUID.randomUUID(), req.scenario(), msg, "CREATE_LIFE_EVENT_WITH_TASKS", payload);
    }

    @Transactional
    public AiDtos.ProposalView confirmProposal(UUID userId, UUID proposalId) {
        AiActionProposalEntity entity = requireOwned(userId, proposalId);
        if (!"PENDING".equals(entity.getStatus())) {
            throw new BadRequestException("Proposal is already " + entity.getStatus());
        }
        AiDtos.ProposalPayload payload = readPayload(entity.getProposedPayloadJson());

        switch (entity.getActionType()) {
            case "CREATE_LIFE_EVENT_WITH_TASKS" -> {
                var event = lifeEventService.create(userId, new LifeEventDtos.CreateLifeEventRequest(
                        payload.eventTitle(),
                        payload.eventDescription(),
                        payload.category() != null ? payload.category() : "PERSONAL",
                        "IN_PROGRESS",
                        Instant.now(),
                        payload.targetDate(),
                        null
                ));
                if (payload.tasks() != null) {
                    for (AiDtos.ProposedTask pt : payload.tasks()) {
                        taskService.create(userId, new TaskDtos.CreateTaskRequest(
                                pt.title(),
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
            case "CREATE_TASKS" -> {
                if (payload.tasks() != null) {
                    for (AiDtos.ProposedTask pt : payload.tasks()) {
                        taskService.create(userId, new TaskDtos.CreateTaskRequest(
                                pt.title(),
                                pt.description(),
                                pt.priority() != null ? pt.priority() : "MEDIUM",
                                null,
                                null,
                                null,
                                null,
                                true
                        ));
                    }
                }
            }
            case "CREATE_REMINDER" -> reminderService.create(userId, new ReminderDtos.CreateReminderRequest(
                    payload.reminderTitle() != null ? payload.reminderTitle() : "AI Reminder",
                    "Created by LifeOS AI Assistant",
                    payload.remindAt() != null ? payload.remindAt() : Instant.now().plus(1, ChronoUnit.DAYS),
                    payload.recurrence() != null ? payload.recurrence() : "NONE",
                    null, null, null
            ));
            default -> { /* SUGGESTION_ONLY */ }
        }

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

    public List<AiDtos.SuggestionView> personalizedSuggestions(UUID userId) {
        long openTasks = taskRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .filter(t -> !"DONE".equals(t.getStatus())).count();
        List<AiDtos.SuggestionView> list = new ArrayList<>();
        if (openTasks > 5) {
            list.add(new AiDtos.SuggestionView(
                    "Prioritize your open tasks",
                    "You have " + openTasks + " pending tasks. Let AI organize a focused daily plan.",
                    "PERSONAL",
                    "Create a focused checklist for my top priorities today"
            ));
        }
        list.add(new AiDtos.SuggestionView(
                "Annual Insurance & Document Audit",
                "Keep policies, IDs, and vehicle papers up to date with automated expiry alerts.",
                "FINANCE",
                "Generate a checklist for renewing insurance and auditing key documents"
        ));
        list.add(new AiDtos.SuggestionView(
                "Upcoming Travel Readiness",
                "Generate passport, booking, and packing checklists in one tap.",
                "TRAVEL",
                "Create a travel preparation checklist for an upcoming international trip"
        ));
        return list;
    }

    public String summarizeDocument(String title, String category, String extractedText) {
        if (llmClient.isConfigured() && extractedText != null && !extractedText.isBlank()) {
            Optional<String> llm = llmClient.complete(
                    "Summarize this personal document in 2-3 concise bullet points highlighting dates, amounts, and action items.",
                    "Title: " + title + "\nCategory: " + category + "\nContent:\n"
                            + extractedText.substring(0, Math.min(extractedText.length(), 4000))
            );
            if (llm.isPresent()) return llm.get();
        }
        return "Summary for " + title + " (" + category + "): Stored securely in your LifeOS Vault. "
                + (extractedText != null && !extractedText.isBlank()
                ? "Detected " + Math.min(extractedText.length(), 5000) + " characters of readable text; review key dates and set an expiry reminder if applicable."
                : "Binary/scanned document stored; attach an expiry date to receive automated renewal alerts.");
    }

    private AiDtos.ProposalPayload buildChecklistPayload(String scenario, String explicitCategory, Instant targetDate) {
        String lower = scenario.toLowerCase();
        String category = explicitCategory != null && !explicitCategory.isBlank() ? explicitCategory.toUpperCase()
                : lower.contains("company") || lower.contains("job") || lower.contains("career") ? "CAREER"
                : lower.contains("travel") || lower.contains("trip") || lower.contains("flight") ? "TRAVEL"
                : lower.contains("insurance") || lower.contains("tax") || lower.contains("bank") ? "FINANCE"
                : lower.contains("car") || lower.contains("vehicle") ? "VEHICLE"
                : lower.contains("home") || lower.contains("house") || lower.contains("move") ? "HOME"
                : lower.contains("study") || lower.contains("degree") || lower.contains("course") ? "EDUCATION"
                : "PERSONAL";

        if (llmClient.isConfigured()) {
            Optional<String> jsonOpt = llmClient.complete(
                    "Return ONLY valid JSON with fields: eventTitle (string), eventDescription (string), tasks (array of {title, priority, description} where priority is LOW|MEDIUM|HIGH|URGENT).",
                    "Create a practical 5-step checklist for: " + scenario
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
                    new AiDtos.ProposedTask("Complete background verification & tax forms", "HIGH", "Submit W-4/PAN/bank details"),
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
            case "FINANCE" -> List.of(
                    new AiDtos.ProposedTask("Review current policy/coverage & premium", "HIGH", "Compare renewal quotes"),
                    new AiDtos.ProposedTask("Upload existing policy PDF to Document Vault", "MEDIUM", "Keep claim info accessible"),
                    new AiDtos.ProposedTask("Update beneficiary & nominee details", "HIGH", "Verify family records"),
                    new AiDtos.ProposedTask("Complete renewal payment before grace period", "URGENT", "Avoid lapse"),
                    new AiDtos.ProposedTask("Set annual renewal reminder for next year", "LOW", "Automate future tracking")
            );
            case "VEHICLE" -> List.of(
                    new AiDtos.ProposedTask("Check registration, insurance & emission certificate", "URGENT", "Verify expiry dates in Vault"),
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
