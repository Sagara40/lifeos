package com.lifeos.user;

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

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

@Service
public class AuthService {
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final UserStreakService streakService;
    private final RestClient restClient;
    private final String googleClientId;

    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            UserStreakService streakService,
            @Value("${lifeos.oauth.google-client-id:}") String googleClientId
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.streakService = streakService;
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

        String token = jwtService.generateToken(user.getId(), user.getEmail());
        return new AuthDtos.AuthResponse(token, AuthDtos.UserProfile.from(user));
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
        String token = jwtService.generateToken(user.getId(), user.getEmail());
        return new AuthDtos.AuthResponse(token, AuthDtos.UserProfile.from(user));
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
        String jwt = jwtService.generateToken(user.getId(), user.getEmail());
        return new AuthDtos.AuthResponse(jwt, AuthDtos.UserProfile.from(user));
    }

    public AuthDtos.UserProfile getProfile(UUID userId) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        return AuthDtos.UserProfile.from(user);
    }

    @Transactional
    public void updateFcmToken(UUID userId, String fcmToken) {
        UserEntity user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
        user.setFcmToken(fcmToken);
        user.setUpdatedAt(Instant.now());
        userRepository.save(user);
    }
}
