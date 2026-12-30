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

    @PostMapping("/refresh")
    public ResponseEntity<AuthDtos.AuthResponse> refresh(@Valid @RequestBody AuthDtos.RefreshTokenRequest req) {
        return ResponseEntity.ok(authService.refresh(req));
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@RequestBody(required = false) AuthDtos.LogoutRequest req) {
        authService.logout(SecurityUtils.currentUserId(), req);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/me")
    public ResponseEntity<AuthDtos.UserProfile> me() {
        return ResponseEntity.ok(authService.getProfile(SecurityUtils.currentUserId()));
    }

    @PutMapping("/profile")
    public ResponseEntity<AuthDtos.UserProfile> updateProfile(@Valid @RequestBody AuthDtos.UpdateProfileRequest req) {
        return ResponseEntity.ok(authService.updateProfile(SecurityUtils.currentUserId(), req));
    }

    @PutMapping("/fcm-token")
    public ResponseEntity<Void> updateFcmToken(@Valid @RequestBody AuthDtos.FcmTokenRequest req) {
        authService.updateFcmToken(SecurityUtils.currentUserId(), req.fcmToken());
        return ResponseEntity.noContent().build();
    }
}
