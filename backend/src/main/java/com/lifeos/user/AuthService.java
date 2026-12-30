package com.lifeos.user;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ConflictException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.security.JwtService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestClient;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.Map;
import java.util.UUID;

@Service
public class AuthService {
    private final UserRepository userRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final UserStreakService streakService;
    private final ObjectMapper objectMapper;
    private final RestClient restClient;
    private final String googleClientId;

    public AuthService(
            UserRepository userRepository,
            RefreshTokenRepository refreshTokenRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            UserStreakService streakService,
            ObjectMapper objectMapper,
            @Value("${lifeos.oauth.google-client-id:}") String googleClientId
    ) {
        this.userRepository = userRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.streakService = streakService;
        this.objectMapper = objectMapper;
        this.restClient = RestClient.create();
        this.googleClientId = googleClientId;
    }

    @Transactional
    public AuthDtos.AuthResponse register(AuthDtos.RegisterRequest req) {
        String email = req.email().trim().toLowerCase();
        if (userRepository.existsByEmailIgnoreCase(email)) {
            throw new ConflictException("An account with this email already exists");
        }
        UserEntity user = new UserEntity();
        user.setId(UUID.randomUUID());
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(req.password()));
        user.setFullName(req.fullName().trim());
        user.setOauthProvider("LOCAL");
        user.setCreatedAt(Instant.now());
        user.setUpdatedAt(Instant.now());
        userRepository.save(user);

        streakService.recordActivity(user.getId(), 10);
        streakService.unlock(user.getId(), "WELCOME", "Welcome to LifeOS", "Created your LifeOS personal space");
        user = userRepository.findById(user.getId()).orElseThrow();

        return issueTokens(user);
    }

    @Transactional
    public AuthDtos.AuthResponse login(AuthDtos.LoginRequest req) {
        UserEntity user = userRepository.findByEmailIgnoreCase(req.email().trim())
                .orElseThrow(() -> new BadCredentialsException("Invalid credentials"));
        if (user.getPasswordHash() == null || !passwordEncoder.matches(req.password(), user.getPasswordHash())) {
            throw new BadCredentialsException("Invalid credentials");
        }
        streakService.recordActivity(user.getId(), 5);
        user = userRepository.findById(user.getId()).orElseThrow();
        return issueTokens(user);
    }

    @Transactional
    @SuppressWarnings("unchecked")
    public AuthDtos.AuthResponse loginWithGoogle(AuthDtos.GoogleOAuthRequest req) {
        Map<String, Object> tokenInfo;
        try {
            tokenInfo = restClient.get()
                    .uri("https://oauth2.googleapis.com/tokeninfo?id_token={token}", req.idToken())
                    .retrieve()
                    .body(Map.class);
        } catch (Exception ex) {
            throw new BadRequestException("Invalid Google ID token");
        }
        if (tokenInfo == null || tokenInfo.get("email") == null) {
            throw new BadRequestException("Google token missing email claim");
        }
        if (googleClientId != null && !googleClientId.isBlank()) {
            Object aud = tokenInfo.get("aud");
            if (!googleClientId.equals(aud)) {
                throw new BadRequestException("Google token audience mismatch");
            }
        }
        String email = tokenInfo.get("email").toString().toLowerCase();
        String sub = String.valueOf(tokenInfo.getOrDefault("sub", ""));
        String name = String.valueOf(tokenInfo.getOrDefault("name", email.split("@")[0]));
        String picture = tokenInfo.get("picture") != null ? tokenInfo.get("picture").toString() : null;

        UserEntity user = userRepository.findByEmailIgnoreCase(email).orElseGet(() -> {
            UserEntity u = new UserEntity();
            u.setId(UUID.randomUUID());
            u.setEmail(email);
            u.setFullName(name);
            u.setAvatarUrl(picture);
            u.setOauthProvider("GOOGLE");
            u.setOauthSubject(sub);
            u.setCreatedAt(Instant.now());
            u.setUpdatedAt(Instant.now());
            return userRepository.save(u);
        });
        streakService.recordActivity(user.getId(), 5);
        user = userRepository.findById(user.getId()).orElseThrow();
        return issueTokens(user);
    }

    @Transactional
    public AuthDtos.AuthResponse refresh(AuthDtos.RefreshTokenRequest req) {
        String hash = sha256(req.refreshToken());
        RefreshTokenEntity stored = refreshTokenRepository.findByTokenHash(hash)
                .orElseThrow(() -> new BadCredentialsException("Invalid refresh token"));
        if (stored.isRevoked() || stored.getExpiresAt().isBefore(Instant.now())) {
            throw new BadCredentialsException("Refresh token expired or revoked");
        }
        stored.setRevoked(true);
        refreshTokenRepository.save(stored);

        UserEntity user = userRepository.findById(stored.getUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        return issueTokens(user);
    }

    @Transactional
    public void logout(UUID userId, AuthDtos.LogoutRequest req) {
        if (req != null && req.refreshToken() != null && !req.refreshToken().isBlank()) {
            refreshTokenRepository.findByTokenHash(sha256(req.refreshToken())).ifPresent(rt -> {
                if (rt.getUserId().equals(userId)) {
                    rt.setRevoked(true);
                    refreshTokenRepository.save(rt);
                }
            });
        } else {
            refreshTokenRepository.deleteByUserId(userId);
        }
    }

    public AuthDtos.UserProfile getProfile(UUID userId) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        return AuthDtos.UserProfile.from(user);
    }

    @Transactional
    public AuthDtos.UserProfile updateProfile(UUID userId, AuthDtos.UpdateProfileRequest req) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        user.setFullName(req.fullName().trim());
        if (req.avatarUrl() != null) {
            user.setAvatarUrl(req.avatarUrl().trim());
        }
        user.setUpdatedAt(Instant.now());
        return AuthDtos.UserProfile.from(userRepository.save(user));
    }

    public AuthDtos.UserPreferencesDto getPreferences(UUID userId) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        try {
            if (user.getPreferencesJson() == null || user.getPreferencesJson().isBlank() || "{}".equals(user.getPreferencesJson())) {
                return AuthDtos.UserPreferencesDto.defaults();
            }
            return objectMapper.readValue(user.getPreferencesJson(), AuthDtos.UserPreferencesDto.class);
        } catch (Exception ex) {
            return AuthDtos.UserPreferencesDto.defaults();
        }
    }

    @Transactional
    public AuthDtos.UserPreferencesDto updatePreferences(UUID userId, AuthDtos.UserPreferencesDto req) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        try {
            user.setPreferencesJson(objectMapper.writeValueAsString(req));
            user.setUpdatedAt(Instant.now());
            userRepository.save(user);
            return req;
        } catch (Exception ex) {
            throw new IllegalStateException("Failed to serialize preferences", ex);
        }
    }

    @Transactional
    public void updateFcmToken(UUID userId, String fcmToken) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        user.setFcmToken(fcmToken);
        user.setUpdatedAt(Instant.now());
        userRepository.save(user);
    }

    private AuthDtos.AuthResponse issueTokens(UserEntity user) {
        String accessToken = jwtService.generateToken(user.getId(), user.getEmail());
        String rawRefresh = UUID.randomUUID() + "." + UUID.randomUUID();
        RefreshTokenEntity rt = new RefreshTokenEntity();
        rt.setId(UUID.randomUUID());
        rt.setUserId(user.getId());
        rt.setTokenHash(sha256(rawRefresh));
        rt.setExpiresAt(Instant.now().plus(30, ChronoUnit.DAYS));
        rt.setRevoked(false);
        rt.setCreatedAt(Instant.now());
        refreshTokenRepository.save(rt);
        return new AuthDtos.AuthResponse(accessToken, rawRefresh, AuthDtos.UserProfile.from(user));
    }

    private String sha256(String raw) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] digest = md.digest(raw.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (Exception ex) {
            throw new IllegalStateException("SHA-256 unavailable", ex);
        }
    }
}
