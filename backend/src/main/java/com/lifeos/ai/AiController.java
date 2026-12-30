package com.lifeos.ai;

import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/ai")
public class AiController {
    private final AiAssistantService aiService;

    public AiController(AiAssistantService aiService) {
        this.aiService = aiService;
    }

    @GetMapping("/status")
    public ResponseEntity<AiDtos.AiStatusView> status() {
        return ResponseEntity.ok(aiService.getStatus());
    }

    @GetMapping("/messages")
    public ResponseEntity<List<AiDtos.ChatMessageView>> messages() {
        return ResponseEntity.ok(aiService.chatHistory(SecurityUtils.currentUserId()));
    }

    @GetMapping("/insights")
    public ResponseEntity<AiDtos.DashboardInsightsView> insights() {
        return ResponseEntity.ok(aiService.getInsights(SecurityUtils.currentUserId()));
    }

    @PostMapping("/chat")
    public ResponseEntity<AiDtos.ProposalView> chat(@Valid @RequestBody AiDtos.ChatRequest req) {
        return ResponseEntity.ok(aiService.chat(SecurityUtils.currentUserId(), req));
    }

    @PostMapping("/checklist")
    public ResponseEntity<AiDtos.ProposalView> checklist(@Valid @RequestBody AiDtos.ChecklistRequest req) {
        return ResponseEntity.ok(aiService.generateChecklist(SecurityUtils.currentUserId(), req));
    }

    @PostMapping("/proposals/{id}/confirm")
    public ResponseEntity<AiDtos.ProposalView> confirm(
            @PathVariable UUID id,
            @RequestBody(required = false) AiDtos.ConfirmProposalRequest req
    ) {
        return ResponseEntity.ok(aiService.confirmProposal(SecurityUtils.currentUserId(), id, req));
    }

    @PostMapping("/proposals/{id}/reject")
    public ResponseEntity<AiDtos.ProposalView> reject(@PathVariable UUID id) {
        return ResponseEntity.ok(aiService.rejectProposal(SecurityUtils.currentUserId(), id));
    }

    @GetMapping("/proposals")
    public ResponseEntity<List<AiDtos.ProposalView>> history() {
        return ResponseEntity.ok(aiService.history(SecurityUtils.currentUserId()));
    }

    @GetMapping("/suggestions")
    public ResponseEntity<List<AiDtos.SuggestionView>> suggestions() {
        return ResponseEntity.ok(aiService.personalizedSuggestions(SecurityUtils.currentUserId()));
    }
}
