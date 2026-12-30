package com.lifeos.vault;

import com.lifeos.security.SecurityUtils;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/documents")
public class DocumentController {
    private final DocumentService documentService;

    public DocumentController(DocumentService documentService) {
        this.documentService = documentService;
    }

    @GetMapping
    public ResponseEntity<List<DocumentDtos.DocumentView>> list(@RequestParam(required = false) String category) {
        return ResponseEntity.ok(documentService.list(SecurityUtils.currentUserId(), category));
    }

    @PostMapping(value = "/upload", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<DocumentDtos.DocumentView> upload(
            @RequestPart("file") MultipartFile file,
            @RequestParam(required = false) String title,
            @RequestParam(required = false, defaultValue = "OTHER") String category,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate expiryDate,
            @RequestParam(required = false) UUID lifeEventId,
            @RequestParam(required = false) UUID familyGroupId
    ) throws IOException {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(documentService.upload(
                        SecurityUtils.currentUserId(), file, title, category, expiryDate, lifeEventId, familyGroupId
                ));
    }

    @GetMapping("/{id}/download")
    public ResponseEntity<byte[]> download(@PathVariable UUID id) {
        DocumentService.LoadedDocument loaded = documentService.download(SecurityUtils.currentUserId(), id);
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.parseMediaType(loaded.document().getContentType()));
        headers.setContentDisposition(ContentDisposition.inline()
                .filename(loaded.document().getFileName()).build());
        return new ResponseEntity<>(loaded.bytes(), headers, HttpStatus.OK);
    }

    @PostMapping("/{id}/summarize")
    public ResponseEntity<DocumentDtos.DocumentView> summarize(
            @PathVariable UUID id,
            @RequestParam(defaultValue = "false") boolean consentGranted
    ) {
        return ResponseEntity.ok(documentService.summarize(SecurityUtils.currentUserId(), id, consentGranted));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable UUID id) {
        documentService.delete(SecurityUtils.currentUserId(), id);
        return ResponseEntity.noContent().build();
    }
}
