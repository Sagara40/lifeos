package com.lifeos.family;

import com.lifeos.security.SecurityUtils;
import com.lifeos.security.UserPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/family")
public class FamilyController {
    private final FamilyService familyService;

    public FamilyController(FamilyService familyService) {
        this.familyService = familyService;
    }

    @GetMapping("/groups")
    public ResponseEntity<List<FamilyDtos.GroupView>> listGroups() {
        return ResponseEntity.ok(familyService.listMyGroups(SecurityUtils.currentUserId()));
    }

    @PostMapping("/groups")
    public ResponseEntity<FamilyDtos.GroupView> createGroup(@Valid @RequestBody FamilyDtos.CreateGroupRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(familyService.createGroup(SecurityUtils.currentUserId(), req));
    }

    @GetMapping("/invitations/pending")
    public ResponseEntity<List<FamilyDtos.MemberView>> pendingInvitations() {
        return ResponseEntity.ok(familyService.listPendingInvites(SecurityUtils.currentUser().email()));
    }

    @PostMapping("/groups/{groupId}/invite")
    public ResponseEntity<FamilyDtos.MemberView> invite(
            @PathVariable UUID groupId,
            @Valid @RequestBody FamilyDtos.InviteRequest req
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(familyService.inviteMember(SecurityUtils.currentUserId(), groupId, req));
    }

    @PostMapping("/invitations/{token}/accept")
    public ResponseEntity<FamilyDtos.MemberView> acceptInvite(@PathVariable String token) {
        UserPrincipal me = SecurityUtils.currentUser();
        return ResponseEntity.ok(familyService.acceptInvite(me.userId(), me.email(), token));
    }

    @PatchMapping("/members/{memberId}/permissions")
    public ResponseEntity<FamilyDtos.MemberView> updatePermissions(
            @PathVariable UUID memberId,
            @RequestBody FamilyDtos.UpdatePermissionsRequest req
    ) {
        return ResponseEntity.ok(familyService.updatePermissions(SecurityUtils.currentUserId(), memberId, req));
    }

    @DeleteMapping("/members/{memberId}")
    public ResponseEntity<Void> removeMember(@PathVariable UUID memberId) {
        familyService.removeMember(SecurityUtils.currentUserId(), memberId);
        return ResponseEntity.noContent().build();
    }
}
