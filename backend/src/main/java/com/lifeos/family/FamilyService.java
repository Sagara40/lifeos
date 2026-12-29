package com.lifeos.family;

import com.lifeos.exception.BadRequestException;
import com.lifeos.exception.ConflictException;
import com.lifeos.exception.ForbiddenException;
import com.lifeos.exception.ResourceNotFoundException;
import com.lifeos.user.UserEntity;
import com.lifeos.user.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.*;

@Service
public class FamilyService {
    private final FamilyGroupRepository groupRepository;
    private final FamilyMemberRepository memberRepository;
    private final UserRepository userRepository;

    public FamilyService(
            FamilyGroupRepository groupRepository,
            FamilyMemberRepository memberRepository,
            UserRepository userRepository
    ) {
        this.groupRepository = groupRepository;
        this.memberRepository = memberRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public FamilyDtos.GroupView createGroup(UUID ownerId, FamilyDtos.CreateGroupRequest req) {
        UserEntity owner = userRepository.findById(ownerId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));

        FamilyGroupEntity group = new FamilyGroupEntity();
        group.setId(UUID.randomUUID());
        group.setName(req.name().trim());
        group.setOwnerId(ownerId);
        group.setCreatedAt(Instant.now());
        groupRepository.save(group);

        FamilyMemberEntity ownerMember = new FamilyMemberEntity();
        ownerMember.setId(UUID.randomUUID());
        ownerMember.setFamilyGroupId(group.getId());
        ownerMember.setUserId(ownerId);
        ownerMember.setInvitedEmail(owner.getEmail());
        ownerMember.setRole("OWNER");
        ownerMember.setCanViewDocuments(true);
        ownerMember.setCanEditTasks(true);
        ownerMember.setStatus("ACCEPTED");
        ownerMember.setCreatedAt(Instant.now());
        ownerMember.setUpdatedAt(Instant.now());
        memberRepository.save(ownerMember);

        return toView(group);
    }

    public List<FamilyDtos.GroupView> listMyGroups(UUID userId) {
        Set<UUID> groupIds = accessibleGroupIds(userId);
        return groupRepository.findAllById(groupIds).stream()
                .map(this::toView)
                .toList();
    }

    public List<FamilyDtos.MemberView> listPendingInvites(String email) {
        return memberRepository.findByInvitedEmailIgnoreCaseAndStatus(email, "PENDING").stream()
                .map(FamilyDtos.MemberView::from)
                .toList();
    }

    @Transactional
    public FamilyDtos.MemberView inviteMember(UUID actorId, UUID groupId, FamilyDtos.InviteRequest req) {
        requireOwnerOrAdmin(actorId, groupId);
        String email = req.email().trim().toLowerCase();
        if (memberRepository.existsByFamilyGroupIdAndInvitedEmailIgnoreCase(groupId, email)) {
            throw new ConflictException("This email is already invited or a member of the group");
        }
        String role = (req.role() == null || req.role().isBlank()) ? "EDITOR" : req.role().toUpperCase();
        if (!Set.of("ADMIN", "EDITOR", "VIEWER").contains(role)) {
            throw new BadRequestException("Invalid role: " + role);
        }

        FamilyMemberEntity member = new FamilyMemberEntity();
        member.setId(UUID.randomUUID());
        member.setFamilyGroupId(groupId);
        member.setInvitedEmail(email);
        userRepository.findByEmailIgnoreCase(email).ifPresent(u -> member.setUserId(u.getId()));
        member.setRole(role);
        member.setCanViewDocuments(req.canViewDocuments());
        member.setCanEditTasks(!"VIEWER".equals(role) && req.canEditTasks());
        member.setStatus("PENDING");
        member.setInviteToken(UUID.randomUUID().toString().replace("-", ""));
        member.setCreatedAt(Instant.now());
        member.setUpdatedAt(Instant.now());
        return FamilyDtos.MemberView.from(memberRepository.save(member));
    }

    @Transactional
    public FamilyDtos.MemberView acceptInvite(UUID userId, String userEmail, String inviteToken) {
        FamilyMemberEntity member = memberRepository.findByInviteToken(inviteToken)
                .orElseThrow(() -> new ResourceNotFoundException("Invitation not found"));
        if (!member.getInvitedEmail().equalsIgnoreCase(userEmail)) {
            throw new ForbiddenException("This invitation is for another email address");
        }
        member.setUserId(userId);
        member.setStatus("ACCEPTED");
        member.setUpdatedAt(Instant.now());
        return FamilyDtos.MemberView.from(memberRepository.save(member));
    }

    @Transactional
    public FamilyDtos.MemberView updatePermissions(UUID actorId, UUID memberId, FamilyDtos.UpdatePermissionsRequest req) {
        FamilyMemberEntity member = memberRepository.findById(memberId)
                .orElseThrow(() -> new ResourceNotFoundException("Family member not found"));
        requireOwnerOrAdmin(actorId, member.getFamilyGroupId());
        if ("OWNER".equals(member.getRole())) {
            throw new BadRequestException("Cannot modify owner permissions");
        }
        if (req.role() != null && !req.role().isBlank()) {
            String role = req.role().toUpperCase();
            if (!Set.of("ADMIN", "EDITOR", "VIEWER").contains(role)) {
                throw new BadRequestException("Invalid role: " + role);
            }
            member.setRole(role);
        }
        if (req.canViewDocuments() != null) {
            member.setCanViewDocuments(req.canViewDocuments());
        }
        if (req.canEditTasks() != null) {
            member.setCanEditTasks(req.canEditTasks());
        }
        member.setUpdatedAt(Instant.now());
        return FamilyDtos.MemberView.from(memberRepository.save(member));
    }

    @Transactional
    public void removeMember(UUID actorId, UUID memberId) {
        FamilyMemberEntity member = memberRepository.findById(memberId)
                .orElseThrow(() -> new ResourceNotFoundException("Family member not found"));
        requireOwnerOrAdmin(actorId, member.getFamilyGroupId());
        if ("OWNER".equals(member.getRole())) {
            throw new BadRequestException("Cannot remove the group owner");
        }
        memberRepository.delete(member);
    }

    public Set<UUID> accessibleGroupIds(UUID userId) {
        Set<UUID> ids = new LinkedHashSet<>();
        groupRepository.findByOwnerId(userId).forEach(g -> ids.add(g.getId()));
        memberRepository.findByUserIdAndStatus(userId, "ACCEPTED").forEach(m -> ids.add(m.getFamilyGroupId()));
        return ids;
    }

    public boolean isMember(UUID userId, UUID groupId) {
        if (groupId == null) return false;
        return groupRepository.findById(groupId).map(g -> g.getOwnerId().equals(userId)).orElse(false)
                || memberRepository.findByFamilyGroupIdAndUserIdAndStatus(groupId, userId, "ACCEPTED").isPresent();
    }

    public boolean canEditGroupTasks(UUID userId, UUID groupId) {
        if (groupId == null) return false;
        if (groupRepository.findById(groupId).map(g -> g.getOwnerId().equals(userId)).orElse(false)) {
            return true;
        }
        return memberRepository.findByFamilyGroupIdAndUserIdAndStatus(groupId, userId, "ACCEPTED")
                .map(FamilyMemberEntity::isCanEditTasks)
                .orElse(false);
    }

    public boolean canViewGroupDocuments(UUID userId, UUID groupId) {
        if (groupId == null) return false;
        if (groupRepository.findById(groupId).map(g -> g.getOwnerId().equals(userId)).orElse(false)) {
            return true;
        }
        return memberRepository.findByFamilyGroupIdAndUserIdAndStatus(groupId, userId, "ACCEPTED")
                .map(FamilyMemberEntity::isCanViewDocuments)
                .orElse(false);
    }

    private void requireOwnerOrAdmin(UUID actorId, UUID groupId) {
        FamilyGroupEntity group = groupRepository.findById(groupId)
                .orElseThrow(() -> new ResourceNotFoundException("Family group not found"));
        if (group.getOwnerId().equals(actorId)) {
            return;
        }
        boolean isAdmin = memberRepository.findByFamilyGroupIdAndUserIdAndStatus(groupId, actorId, "ACCEPTED")
                .map(m -> "ADMIN".equals(m.getRole()))
                .orElse(false);
        if (!isAdmin) {
            throw new ForbiddenException("Only family group owners or admins can manage members");
        }
    }

    private FamilyDtos.GroupView toView(FamilyGroupEntity group) {
        List<FamilyDtos.MemberView> members = memberRepository.findByFamilyGroupId(group.getId()).stream()
                .map(FamilyDtos.MemberView::from)
                .toList();
        return new FamilyDtos.GroupView(group.getId(), group.getName(), group.getOwnerId(), group.getCreatedAt(), members);
    }
}
