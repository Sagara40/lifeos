import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  String _tab = 'ACTIVE'; // ACTIVE | COMPLETED

  void _createReminder() {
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
                  await ref.read(lifeOsStoreProvider.notifier).createReminder(
                        titleCtrl.text.trim(),
                        notesCtrl.text.trim(),
                        recurrence,
                        DateTime.now().add(Duration(hours: hoursFromNow)),
                      );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    LifeOsFeedback.showSuccess(context, 'Reminder scheduled');
                  }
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
  Widget build(BuildContext context) {
    final asyncData = ref.watch(lifeOsStoreProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Reminders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createReminder,
        icon: const Icon(LucideIcons.bellPlus),
        label: const Text('Reminder'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: ['ACTIVE', 'COMPLETED'].map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t == 'ACTIVE' ? 'Active' : 'Completed'),
                    selected: _tab == t,
                    onSelected: (_) => setState(() => _tab = t),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: asyncData.when(
              loading: () => const LoadingSkeletonList(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
              ),
              data: (data) {
                final items = data.reminders.where((r) => (r['status'] ?? 'ACTIVE') == _tab).toList();
                if (items.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: LucideIcons.bellRing,
                        title: _tab == 'ACTIVE' ? 'No active reminders' : 'No completed reminders',
                        subtitle: 'Set recurring bills, insurance renewals, or daily habits.',
                        actionLabel: 'Add Reminder',
                        onAction: _createReminder,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(lifeOsStoreProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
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
                                  if ((r['notes'] ?? '').toString().isNotEmpty)
                                    Text(r['notes'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  const SizedBox(height: 2),
                                  Text('$formatted · ${r['recurrence']}',
                                      style: const TextStyle(fontSize: 11, color: LifeOsColors.cyan, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            if (_tab == 'ACTIVE') ...[
                              TextButton(
                                onPressed: () async {
                                  HapticFeedback.selectionClick();
                                  await ref.read(lifeOsStoreProvider.notifier).snoozeReminder(r['id'].toString(), 60);
                                  if (mounted) LifeOsFeedback.showSuccess(context, 'Snoozed +1 hour');
                                },
                                child: const Text('+1h'),
                              ),
                              IconButton(
                                tooltip: 'Mark Done',
                                onPressed: () => ref.read(lifeOsStoreProvider.notifier).completeReminder(r['id'].toString()),
                                icon: const Icon(LucideIcons.checkCircle2, size: 19, color: LifeOsColors.emerald),
                              ),
                            ],
                            IconButton(
                              onPressed: () => ref.read(lifeOsStoreProvider.notifier).deleteReminder(r['id'].toString()),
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
          ),
        ],
      ),
    );
  }
}
