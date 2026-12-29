import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

final familyGroupsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(dioProvider).get('/family/groups');
  return List<Map<String, dynamic>>.from(
    (res.data as List).map((e) => Map<String, dynamic>.from(e)),
  );
});

final pendingInvitesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(dioProvider).get('/family/invitations/pending');
  return List<Map<String, dynamic>>.from(
    (res.data as List).map((e) => Map<String, dynamic>.from(e)),
  );
});

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  void _createGroup(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Family Space'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'e.g. Rivera Household')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await ref.read(dioProvider).post('/family/groups', data: {'name': ctrl.text.trim()});
              ref.invalidate(familyGroupsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _inviteMember(BuildContext context, WidgetRef ref, String groupId) {
    final emailCtrl = TextEditingController();
    String role = 'EDITOR';
    bool canViewDocs = false;
    bool canEditTasks = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Invite Family Member',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Address')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: role,
                items: const ['ADMIN', 'EDITOR', 'VIEWER']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setModalState(() => role = v ?? 'EDITOR'),
                decoration: const InputDecoration(labelText: 'Role'),
              ),
              SwitchListTile(
                title: const Text('Can view shared documents'),
                value: canViewDocs,
                onChanged: (v) => setModalState(() => canViewDocs = v),
              ),
              SwitchListTile(
                title: const Text('Can edit shared tasks'),
                value: canEditTasks,
                onChanged: (v) => setModalState(() => canEditTasks = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (emailCtrl.text.trim().isEmpty) return;
                  await ref.read(dioProvider).post('/family/groups/$groupId/invite', data: {
                    'email': emailCtrl.text.trim(),
                    'role': role,
                    'canViewDocuments': canViewDocs,
                    'canEditTasks': canEditTasks,
                  });
                  ref.invalidate(familyGroupsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Send Invitation'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncGroups = ref.watch(familyGroupsProvider);
    final asyncInvites = ref.watch(pendingInvitesProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createGroup(context, ref),
        icon: const Icon(LucideIcons.users),
        label: const Text('New Group'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(familyGroupsProvider);
          ref.invalidate(pendingInvitesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
          children: [
            asyncInvites.when(
              data: (invites) {
                if (invites.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pending Invitations',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    ...invites.map((inv) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            child: Row(
                              children: [
                                const Icon(LucideIcons.mailPlus, color: LifeOsColors.cyan),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text('Invited as ${inv['role']}',
                                      style: const TextStyle(fontWeight: FontWeight.w600)),
                                ),
                                FilledButton(
                                  onPressed: () async {
                                    await ref
                                        .read(dioProvider)
                                        .post('/family/invitations/${inv['inviteToken']}/accept');
                                    ref.invalidate(pendingInvitesProvider);
                                    ref.invalidate(familyGroupsProvider);
                                  },
                                  child: const Text('Accept'),
                                ),
                              ],
                            ),
                          ),
                        )),
                    const SizedBox(height: 12),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            asyncGroups.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
              data: (groups) {
                if (groups.isEmpty) {
                  return EmptyStateCard(
                    icon: LucideIcons.users,
                    title: 'No family spaces yet',
                    subtitle: 'Create a shared household space to collaborate on tasks and documents with granular permissions.',
                    actionLabel: 'Create Family Space',
                    onAction: () => _createGroup(context, ref),
                  );
                }
                return Column(
                  children: groups.map((g) {
                    final members = List<Map<String, dynamic>>.from(
                      (g['members'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(g['name'] ?? '',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800)),
                                TextButton.icon(
                                  onPressed: () => _inviteMember(context, ref, g['id'].toString()),
                                  icon: const Icon(LucideIcons.userPlus, size: 16),
                                  label: const Text('Invite'),
                                ),
                              ],
                            ),
                            const Divider(),
                            ...members.map((m) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    backgroundColor: LifeOsColors.primary.withValues(alpha: 0.18),
                                    child: Text(
                                      (m['invitedEmail'] ?? 'U').toString().substring(0, 1).toUpperCase(),
                                      style: const TextStyle(color: LifeOsColors.primary, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  title: Text(m['invitedEmail'] ?? '', style: const TextStyle(fontSize: 13)),
                                  subtitle: Text(
                                    '${m['role']} · ${m['status']} · Docs: ${m['canViewDocuments'] == true ? 'Yes' : 'No'}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: m['role'] == 'OWNER'
                                      ? const Chip(label: Text('Owner', style: TextStyle(fontSize: 11)))
                                      : IconButton(
                                          tooltip: 'Toggle Doc Access',
                                          icon: Icon(
                                            m['canViewDocuments'] == true
                                                ? LucideIcons.fileCheck
                                                : LucideIcons.fileLock,
                                            size: 18,
                                          ),
                                          onPressed: () async {
                                            await ref.read(dioProvider).patch(
                                              '/family/members/${m['id']}/permissions',
                                              data: {'canViewDocuments': !(m['canViewDocuments'] == true)},
                                            );
                                            ref.invalidate(familyGroupsProvider);
                                          },
                                        ),
                                )),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
