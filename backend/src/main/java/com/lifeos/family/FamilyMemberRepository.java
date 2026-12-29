package com.lifeos.family;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface FamilyMemberRepository extends JpaRepository<FamilyMemberEntity, UUID> {
    List<FamilyMemberEntity> findByFamilyGroupId(UUID familyGroupId);
    List<FamilyMemberEntity> findByUserIdAndStatus(UUID userId, String status);
    List<FamilyMemberEntity> findByInvitedEmailIgnoreCaseAndStatus(String email, String status);
    Optional<FamilyMemberEntity> findByFamilyGroupIdAndUserIdAndStatus(UUID groupId, UUID userId, String status);
    Optional<FamilyMemberEntity> findByInviteToken(String inviteToken);
    boolean existsByFamilyGroupIdAndInvitedEmailIgnoreCase(UUID groupId, String email);
}
