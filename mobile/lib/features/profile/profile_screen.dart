import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenFamily;

  const ProfileScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenFamily,
  });

  void _editName(BuildContext context, WidgetRef ref, String currentName) {
    final ctrl = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile Name'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Full Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              ref.read(lifeOsStoreProvider.notifier).updateProfileName(ctrl.text);
              Navigator.pop(ctx);
              LifeOsFeedback.showSuccess(context, 'Profile updated');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(lifeOsStoreProvider);
    final isDemo = ref.watch(isDemoModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(onPressed: onOpenSettings, icon: const Icon(LucideIcons.settings)),
        ],
      ),
      body: asyncData.when(
        loading: () => const LoadingSkeletonList(),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
        ),
        data: (data) {
          final p = data.profile;
          final name = (p['fullName'] ?? 'LifeOS User').toString();
          final email = (p['email'] ?? '').toString();
          final streak = (p['dailyStreak'] ?? 0) as int;
          final longest = (p['longestStreak'] ?? 0) as int;
          final xp = (p['xpPoints'] ?? 0) as int;
          final level = (xp ~/ 250) + 1;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
            children: [
              GlassCard(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C5CFF), Color(0xFF22D3EE)],
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white24,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'L',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(LucideIcons.edit, color: Colors.white70, size: 16),
                                onPressed: () => _editName(context, ref, name),
                              ),
                            ],
                          ),
                          Text(email, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Level $level · ${isDemo ? 'Demo Space' : (p['oauthProvider'] ?? 'LOCAL')}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      child: Column(
                        children: [
                          const Icon(LucideIcons.flame, color: LifeOsColors.amber, size: 24),
                          const SizedBox(height: 6),
                          Text('$streak days', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const Text('Current Streak', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassCard(
                      child: Column(
                        children: [
                          const Icon(LucideIcons.zap, color: LifeOsColors.cyan, size: 24),
                          const SizedBox(height: 6),
                          Text('$xp XP', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('Best: ${longest}d', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Achievements (${data.achievements.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...data.achievements.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: LifeOsColors.amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(LucideIcons.award, color: LifeOsColors.amber),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(a['description'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 10),
              GlassCard(
                onTap: onOpenFamily,
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(LucideIcons.users, color: LifeOsColors.primary),
                  title: Text('Family Sharing & Permissions', style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Icon(LucideIcons.chevronRight),
                ),
              ),
              const SizedBox(height: 10),
              GlassCard(
                onTap: onOpenSettings,
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(LucideIcons.settings, color: LifeOsColors.cyan),
                  title: Text('App Settings & Connection', style: TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Icon(LucideIcons.chevronRight),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
