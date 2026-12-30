package com.lifeos.vault;

import com.lifeos.ai.AiAssistantService;
import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.family.FamilyService;
import com.lifeos.reminder.ReminderDtos;
import com.lifeos.reminder.ReminderService;
import com.lifeos.storage.StorageService;
import com.lifeos.user.UserStreakService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Service
public class DocumentService {
    private static final Set<String> VALID_CATEGORIES = Set.of(
            "IDENTITY", "FINANCE", "INSURANCE", "VEHICLE", "HOME", "EDUCATION", "TRAVEL", "MEDICAL", "OTHER"
    );

    private final DocumentRepository documentRepository;
    private final StorageService storageService;
    private final FamilyService familyService;
    private final ReminderService reminderService;
    private final AiAssistantService aiAssistantService;
    private final UserStreakService streakService;

    public DocumentService(
            DocumentRepository documentRepository,
            StorageService storageService,
            FamilyService familyService,
            ReminderService reminderService,
            AiAssistantService aiAssistantService,
            UserStreakService streakService
    ) {
        this.documentRepository = documentRepository;
        this.storageService = storageService;
        this.familyService = familyService;
        this.reminderService = reminderService;
        this.aiAssistantService = aiAssistantService;
        this.streakService = streakService;
    }

    public List<DocumentDtos.DocumentView> list(UUID userId, String category) {
        Set<UUID> groups = familyService.accessibleGroupIds(userId).stream()
                .filter(gid -> familyService.canViewGroupDocuments(userId, gid))
                .collect(java.util.stream.Collectors.toSet());
        List<DocumentEntity> docs = groups.isEmpty()
                ? documentRepository.findByUserIdOrderByCreatedAtDesc(userId)
                : documentRepository.findAccessible(userId, groups);

        return docs.stream()
                .filter(d -> category == null || category.isBlank() || d.getCategory().equalsIgnoreCase(category))
                .map(DocumentDtos.DocumentView::from)
                .toList();
    }

    @Transactional
    public DocumentDtos.DocumentView upload(
            UUID userId,
            MultipartFile file,
            String title,
            String category,
            LocalDate expiryDate,
            UUID lifeEventId,
            UUID familyGroupId
    ) throws IOException {
        if (file == null || file.isEmpty()) {
            throw new BadRequestException("File is required");
        }
        String cat = (category == null || category.isBlank()) ? "OTHER" : category.trim().toUpperCase();
        if (!VALID_CATEGORIES.contains(cat)) {
            throw new BadRequestException("Invalid document category: " + cat);
        }
        if (familyGroupId != null && !familyService.isMember(userId, familyGroupId)) {
            throw new ForbiddenException("You are not a member of this family group");
        }

        UUID docId = UUID.randomUUID();
        String originalName = file.getOriginalFilename() != null ? file.getOriginalFilename() : "document.bin";
        String safeName = originalName.replaceAll("[^a-zA-Z0-9._-]", "_");
        String storageKey = userId + "/" + docId + "_" + safeName;
        String contentType = file.getContentType() != null ? file.getContentType() : "application/octet-stream";

        storageService.store(storageKey, file.getInputStream(), file.getSize(), contentType);

        DocumentEntity doc = new DocumentEntity();
        doc.setId(docId);
        doc.setUserId(userId);
        doc.setLifeEventId(lifeEventId);
        doc.setFamilyGroupId(familyGroupId);
        doc.setTitle(title != null && !title.isBlank() ? title.trim() : originalName);
        doc.setCategory(cat);
        doc.setFileName(originalName);
        doc.setContentType(contentType);
        doc.setFileSize(file.getSize());
        doc.setStorageKey(storageKey);
        doc.setExpiryDate(expiryDate);
        doc.setCreatedAt(Instant.now());
        doc.setUpdatedAt(Instant.now());
        documentRepository.save(doc);

        if (expiryDate != null) {
            LocalDate alertDate = expiryDate.minusDays(14).isAfter(LocalDate.now(ZoneOffset.UTC))
                    ? expiryDate.minusDays(14)
                    : expiryDate;
            reminderService.create(userId, new ReminderDtos.CreateReminderRequest(
                    "Document Expiring: " + doc.getTitle(),
                    "Your " + cat.toLowerCase() + " document expires on " + expiryDate,
                    alertDate.atStartOfDay().toInstant(ZoneOffset.UTC),
                    "NONE",
                    lifeEventId,
                    docId,
                    null
            ));
        }

        streakService.recordActivity(userId, 15);
        return DocumentDtos.DocumentView.from(doc);
    }

    public LoadedDocument download(UUID userId, UUID docId) {
        DocumentEntity doc = requireReadable(userId, docId);
        byte[] bytes = storageService.load(doc.getStorageKey());
        return new LoadedDocument(doc, bytes);
    }

    @Transactional
    public DocumentDtos.DocumentView summarize(UUID userId, UUID docId, boolean consentGranted) {
        DocumentEntity doc = requireReadable(userId, docId);
        if (aiAssistantService.getStatus().externalProviderConfigured() && !consentGranted) {
            throw new BadRequestException("Explicit user consent is required before sharing private documents with external AI.");
        }
        String text = "";
        if (doc.getContentType().startsWith("text/") || doc.getContentType().contains("json")) {
            byte[] bytes = storageService.load(doc.getStorageKey());
            text = new String(bytes, StandardCharsets.UTF_8);
        }
        var intel = aiAssistantService.analyzeDocument(userId, doc.getTitle(), doc.getCategory(), text);
        doc.setAiSummary(intel.summary());
        if (doc.getExpiryDate() == null && intel.detectedExpiryDate() != null) {
            try {
                doc.setExpiryDate(LocalDate.parse(intel.detectedExpiryDate()));
            } catch (Exception ignored) {}
        }
        doc.setUpdatedAt(Instant.now());
        documentRepository.save(doc);
        return DocumentDtos.DocumentView.from(doc);
    }

    @Transactional
    public void delete(UUID userId, UUID docId) {
        DocumentEntity doc = documentRepository.findById(docId)
                .orElseThrow(() -> new ResourceNotFoundException("Document not found"));
        if (!doc.getUserId().equals(userId)) {
            throw new ForbiddenException("Only the document owner can delete it");
        }
        storageService.delete(doc.getStorageKey());
        documentRepository.delete(doc);
    }

    private DocumentEntity requireReadable(UUID userId, UUID docId) {
        DocumentEntity doc = documentRepository.findById(docId)
                .orElseThrow(() -> new ResourceNotFoundException("Document not found"));
        boolean ok = doc.getUserId().equals(userId)
                || (doc.getFamilyGroupId() != null && familyService.canViewGroupDocuments(userId, doc.getFamilyGroupId()));
        if (!ok) {
            throw new ForbiddenException("You do not have permission to view this document");
        }
        return doc;
    }

    public record LoadedDocument(DocumentEntity document, byte[] bytes) {}
}
