import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../dashboard/dashboard_screen.dart';

final remindersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(dioProvider).get('/reminders');
  return List<Map<String, dynamic>>.from(
    (res.data as List).map((e) => Map<String, dynamic>.from(e)),
  );
});

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  void _createReminder(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String recurrence = 'NONE';
    int hoursFromNow = 24;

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
              Text('New Smart Reminder',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Reminder Title')),
              const SizedBox(height: 12),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: recurrence,
                items: const ['NONE', 'DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setModalState(() => recurrence = v ?? 'NONE'),
                decoration: const InputDecoration(labelText: 'Recurrence'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: hoursFromNow,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('In 1 hour')),
                  DropdownMenuItem(value: 24, child: Text('Tomorrow')),
                  DropdownMenuItem(value: 168, child: Text('In 1 week')),
                ],
                onChanged: (v) => setModalState(() => hoursFromNow = v ?? 24),
                decoration: const InputDecoration(labelText: 'When'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final remindAt = DateTime.now().toUtc().add(Duration(hours: hoursFromNow)).toIso8601String();
                  await ref.read(dioProvider).post('/reminders', data: {
                    'title': titleCtrl.text.trim(),
                    'notes': notesCtrl.text.trim(),
                    'recurrence': recurrence,
                    'remindAt': remindAt,
                  });
                  ref.invalidate(remindersProvider);
                  ref.invalidate(dashboardProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Schedule Reminder'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncReminders = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Reminders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createReminder(context, ref),
        icon: const Icon(LucideIcons.bellPlus),
        label: const Text('Reminder'),
      ),
      body: asyncReminders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          if (items.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                EmptyStateCard(
                  icon: LucideIcons.bellRing,
                  title: 'No reminders scheduled',
                  subtitle: 'Set recurring bills, insurance renewals, or daily habits.',
                  actionLabel: 'Add Reminder',
                  onAction: () => _createReminder(context, ref),
                ),
              ],
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(remindersProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = items[i];
                final dt = DateTime.tryParse(r['remindAt']?.toString() ?? '')?.toLocal();
                final formatted = dt != null ? DateFormat('MMM d, h:mm a').format(dt) : '';
                return GlassCard(
                  child: Row(
                    children: [
                      const Icon(LucideIcons.bell, color: LifeOsColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('$formatted · ${r['recurrence']}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          HapticFeedback.selectionClick();
                          await ref.read(dioProvider).post('/reminders/${r['id']}/snooze', data: {'minutes': 60});
                          ref.invalidate(remindersProvider);
                        },
                        child: const Text('+1h'),
                      ),
                      IconButton(
                        onPressed: () async {
                          await ref.read(dioProvider).delete('/reminders/${r['id']}');
                          ref.invalidate(remindersProvider);
                          ref.invalidate(dashboardProvider);
                        },
                        icon: const Icon(LucideIcons.trash2, size: 18, color: LifeOsColors.coral),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
