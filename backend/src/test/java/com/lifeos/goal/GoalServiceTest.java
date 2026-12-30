package com.lifeos.goal;

import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.user.UserStreakService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class GoalServiceTest {

    @Mock
    private GoalRepository goalRepository;

    @Mock
    private UserStreakService streakService;

    @InjectMocks
    private GoalService goalService;

    @Test
    void updateProgressMarksGoalCompletedWhenTargetReached() {
        UUID userId = UUID.randomUUID();
        UUID goalId = UUID.randomUUID();

        GoalEntity entity = new GoalEntity();
        entity.setId(goalId);
        entity.setUserId(userId);
        entity.setTitle("Save Emergency Fund");
        entity.setTargetValue(100.0);
        entity.setCurrentValue(80.0);
        entity.setStatus("ACTIVE");

        when(goalRepository.findById(goalId)).thenReturn(Optional.of(entity));
        when(goalRepository.save(any())).thenAnswer(inv -> inv.getArgument(0));

        GoalDtos.GoalView res = goalService.updateProgress(userId, goalId, new GoalDtos.ProgressRequest(25.0, null));

        assertThat(res.currentValue()).isEqualTo(105.0);
        assertThat(res.progressPercent()).isEqualTo(100);
        assertThat(res.status()).isEqualTo("COMPLETED");
        verify(streakService).recordActivity(userId, 30);
    }

    @Test
    void updateProgressRejectsNegativeValueAndNonOwner() {
        UUID ownerId = UUID.randomUUID();
        UUID otherId = UUID.randomUUID();
        UUID goalId = UUID.randomUUID();

        GoalEntity entity = new GoalEntity();
        entity.setId(goalId);
        entity.setUserId(ownerId);
        entity.setCurrentValue(10.0);
        entity.setTargetValue(100.0);

        when(goalRepository.findById(goalId)).thenReturn(Optional.of(entity));

        assertThatThrownBy(() -> goalService.updateProgress(otherId, goalId, new GoalDtos.ProgressRequest(5.0, null)))
                .isInstanceOf(ForbiddenException.class);

        assertThatThrownBy(() -> goalService.updateProgress(ownerId, goalId, new GoalDtos.ProgressRequest(-20.0, null)))
                .isInstanceOf(BadRequestException.class);
    }
}
