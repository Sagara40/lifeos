import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../auth/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pushNotifications = true;
  bool _biometricLock = false;
  bool _expiryAlerts = true;

  void _editBackendUrl() {
    final ctrl = TextEditingController(text: ref.read(apiBaseUrlProvider));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend API URL'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'API Base URL')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              ref.read(apiBaseUrlProvider.notifier).setUrl(ctrl.text);
              Navigator.pop(ctx);
              LifeOsFeedback.showSuccess(context, 'Backend URL saved');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final apiUrl = ref.watch(apiBaseUrlProvider);
    final isDemo = ref.watch(isDemoModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          GlassCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(isDark ? LucideIcons.moon : LucideIcons.sun, color: LifeOsColors.primary),
              title: const Text('Dark Theme (Obsidian)', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Switch between Obsidian Dark and Alabaster Light'),
              value: isDark,
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
            ),
          ),
          const SizedBox(height: 18),
          Text('Notifications & Security', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          GlassCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(LucideIcons.bellRing, color: LifeOsColors.cyan),
                  title: const Text('Smart Push Reminders (FCM)', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: _pushNotifications,
                  onChanged: (v) => setState(() => _pushNotifications = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(LucideIcons.alertTriangle, color: LifeOsColors.amber),
                  title: const Text('14-Day Document Expiry Alerts', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: _expiryAlerts,
                  onChanged: (v) => setState(() => _expiryAlerts = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(LucideIcons.shieldCheck, color: LifeOsColors.emerald),
                  title: const Text('Vault Biometric Lock', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: _biometricLock,
                  onChanged: (v) => setState(() => _biometricLock = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Environment & Data', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          GlassCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.server, color: LifeOsColors.primary),
                  title: const Text('Backend API Endpoint', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(apiUrl, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: _editBackendUrl,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.sparkles, color: LifeOsColors.cyan),
                  title: Text(isDemo ? 'Mode: Interactive Demo Data' : 'Mode: Live Cloud Run Backend',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Switch to Demo Space or Sign In for Live Sync'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: LifeOsColors.coral,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(LucideIcons.logOut),
            label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
