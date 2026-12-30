package com.lifeos.user;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public final class AuthDtos {
    private AuthDtos() {}

    public record RegisterRequest(
            @NotBlank @Email String email,
            @NotBlank @Size(min = 8, max = 100) String password,
            @NotBlank @Size(min = 2, max = 120) String fullName
    ) {}

    public record LoginRequest(
            @NotBlank @Email String email,
            @NotBlank String password
    ) {}

    public record GoogleOAuthRequest(
            @NotBlank String idToken
    ) {}

    public record RefreshTokenRequest(
            @NotBlank String refreshToken
    ) {}

    public record LogoutRequest(
            String refreshToken
    ) {}

    public record UpdateProfileRequest(
            @NotBlank @Size(min = 2, max = 120) String fullName,
            String avatarUrl
    ) {}

    public record UserPreferencesDto(
            String theme,
            boolean pushNotifications,
            boolean expiryAlerts,
            @Min(1) @Max(90) int expiryLeadDays,
            String locale
    ) {
        public static UserPreferencesDto defaults() {
            return new UserPreferencesDto("DARK", true, true, 14, "en-IN");
        }
    }

    public record FcmTokenRequest(
            @NotBlank String fcmToken
    ) {}

    public record UserProfile(
            UUID id,
            String email,
            String fullName,
            String avatarUrl,
            String oauthProvider,
            int dailyStreak,
            int longestStreak,
            int xpPoints
    ) {
        public static UserProfile from(UserEntity u) {
            return new UserProfile(
                    u.getId(),
                    u.getEmail(),
                    u.getFullName(),
                    u.getAvatarUrl(),
                    u.getOauthProvider(),
                    u.getDailyStreak(),
                    u.getLongestStreak(),
                    u.getXpPoints()
            );
        }
    }

    public record AuthResponse(
            String accessToken,
            String refreshToken,
            UserProfile user
    ) {}
}
