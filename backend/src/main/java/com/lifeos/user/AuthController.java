package com.lifeos.user;

import com.lifeos.security.SecurityUtils;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {
    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthDtos.AuthResponse> register(@Valid @RequestBody AuthDtos.RegisterRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(authService.register(req));
    }

    @PostMapping("/login")
    public ResponseEntity<AuthDtos.AuthResponse> login(@Valid @RequestBody AuthDtos.LoginRequest req) {
        return ResponseEntity.ok(authService.login(req));
    }

    @PostMapping("/oauth/google")
    public ResponseEntity<AuthDtos.AuthResponse> googleOAuth(@Valid @RequestBody AuthDtos.GoogleOAuthRequest req) {
        return ResponseEntity.ok(authService.loginWithGoogle(req));
    }

    @GetMapping("/me")
    public ResponseEntity<AuthDtos.UserProfile> me() {
        return ResponseEntity.ok(authService.getProfile(SecurityUtils.currentUserId()));
    }

    @PutMapping("/fcm-token")
    public ResponseEntity<Void> updateFcmToken(@Valid @RequestBody AuthDtos.FcmTokenRequest req) {
        authService.updateFcmToken(SecurityUtils.currentUserId(), req.fcmToken());
        return ResponseEntity.noContent().build();
    }
}
