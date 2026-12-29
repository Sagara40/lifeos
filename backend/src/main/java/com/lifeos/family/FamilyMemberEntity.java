package com.lifeos.family;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "family_members")
public class FamilyMemberEntity {
    @Id
    private UUID id;

    @Column(name = "family_group_id", nullable = false)
    private UUID familyGroupId;

    @Column(name = "user_id")
    private UUID userId;

    @Column(name = "invited_email", nullable = false, length = 255)
    private String invitedEmail;

    @Column(nullable = false, length = 24)
    private String role = "EDITOR";

    @Column(name = "can_view_documents", nullable = false)
    private boolean canViewDocuments = false;

    @Column(name = "can_edit_tasks", nullable = false)
    private boolean canEditTasks = true;

    @Column(nullable = false, length = 24)
    private String status = "PENDING";

    @Column(name = "invite_token", unique = true, length = 128)
    private String inviteToken;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt = Instant.now();

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt = Instant.now();

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }
    public UUID getFamilyGroupId() { return familyGroupId; }
    public void setFamilyGroupId(UUID familyGroupId) { this.familyGroupId = familyGroupId; }
    public UUID getUserId() { return userId; }
    public void setUserId(UUID userId) { this.userId = userId; }
    public String getInvitedEmail() { return invitedEmail; }
    public void setInvitedEmail(String invitedEmail) { this.invitedEmail = invitedEmail; }
    public String getRole() { return role; }
    public void setRole(String role) { this.role = role; }
    public boolean isCanViewDocuments() { return canViewDocuments; }
    public void setCanViewDocuments(boolean canViewDocuments) { this.canViewDocuments = canViewDocuments; }
    public boolean isCanEditTasks() { return canEditTasks; }
    public void setCanEditTasks(boolean canEditTasks) { this.canEditTasks = canEditTasks; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getInviteToken() { return inviteToken; }
    public void setInviteToken(String inviteToken) { this.inviteToken = inviteToken; }
    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
