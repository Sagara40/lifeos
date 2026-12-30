package com.lifeos.user;

import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/preferences")
public class PreferencesController {
    private final AuthService authService;

    public PreferencesController(AuthService authService) {
        this.authService = authService;
    }

    @GetMapping
    public ResponseEntity<AuthDtos.UserPreferencesDto> getPreferences() {
        return ResponseEntity.ok(authService.getPreferences(SecurityUtils.currentUserId()));
    }

    @PutMapping
    public ResponseEntity<AuthDtos.UserPreferencesDto> updatePreferences(
            @Valid @RequestBody AuthDtos.UserPreferencesDto req
    ) {
        return ResponseEntity.ok(authService.updatePreferences(SecurityUtils.currentUserId(), req));
    }
}
