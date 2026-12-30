package com.lifeos.user;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifeos.exception.ConflictException;
import com.lifeos.security.JwtService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock private UserRepository userRepository;
    @Mock private RefreshTokenRepository refreshTokenRepository;
    @Mock private PasswordEncoder passwordEncoder;
    @Mock private JwtService jwtService;
    @Mock private UserStreakService streakService;

    private AuthService authService;

    @BeforeEach
    void setUp() {
        authService = new AuthService(
                userRepository,
                refreshTokenRepository,
                passwordEncoder,
                jwtService,
                streakService,
                new ObjectMapper(),
                ""
        );
    }

    @Test
    void registerRejectsDuplicateEmail() {
        when(userRepository.existsByEmailIgnoreCase("dup@lifeos.app")).thenReturn(true);
        assertThatThrownBy(() -> authService.register(new AuthDtos.RegisterRequest("dup@lifeos.app", "Password123!", "Dup")))
                .isInstanceOf(ConflictException.class);
    }

    @Test
    void refreshRejectsRevokedToken() {
        RefreshTokenEntity rt = new RefreshTokenEntity();
        rt.setId(UUID.randomUUID());
        rt.setUserId(UUID.randomUUID());
        rt.setRevoked(true);
        rt.setExpiresAt(Instant.now().plus(1, ChronoUnit.DAYS));

        when(refreshTokenRepository.findByTokenHash(any())).thenReturn(Optional.of(rt));

        assertThatThrownBy(() -> authService.refresh(new AuthDtos.RefreshTokenRequest("some-token")))
                .isInstanceOf(BadCredentialsException.class);
    }

    @Test
    void getPreferencesReturnsDefaultsWhenEmpty() {
        UUID userId = UUID.randomUUID();
        UserEntity user = new UserEntity();
        user.setId(userId);
        user.setPreferencesJson("{}");

        when(userRepository.findById(userId)).thenReturn(Optional.of(user));

        AuthDtos.UserPreferencesDto prefs = authService.getPreferences(userId);
        assertThat(prefs.theme()).isEqualTo("DARK");
        assertThat(prefs.expiryLeadDays()).isEqualTo(14);
    }
}
