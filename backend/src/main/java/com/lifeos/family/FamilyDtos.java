package com.lifeos.family;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class FamilyDtos {
    private FamilyDtos() {}

    public record CreateGroupRequest(
            @NotBlank @Size(min = 2, max = 120) String name
    ) {}

    public record InviteRequest(
            @NotBlank @Email String email,
            String role,
            boolean canViewDocuments,
            boolean canEditTasks
    ) {}

    public record UpdatePermissionsRequest(
            String role,
            Boolean canViewDocuments,
            Boolean canEditTasks
    ) {}

    public record MemberView(
            UUID id,
            UUID userId,
            String invitedEmail,
            String role,
            boolean canViewDocuments,
            boolean canEditTasks,
            String status,
            String inviteToken,
            Instant createdAt
    ) {
        public static MemberView from(FamilyMemberEntity m) {
            return new MemberView(
                    m.getId(),
                    m.getUserId(),
                    m.getInvitedEmail(),
                    m.getRole(),
                    m.isCanViewDocuments(),
                    m.isCanEditTasks(),
                    m.getStatus(),
                    m.getInviteToken(),
                    m.getCreatedAt()
            );
        }
    }

    public record GroupView(
            UUID id,
            String name,
            UUID ownerId,
            Instant createdAt,
            List<MemberView> members
    ) {}
}
