import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../dashboard/dashboard_screen.dart';

final lifeEventsProvider = FutureProvider.family<List<Map<String, dynamic>>, String?>((ref, category) async {
  final res = await ref.read(dioProvider).get(
        '/life-events',
        queryParameters: category == null ? null : {'category': category},
      );
  return List<Map<String, dynamic>>.from(
    (res.data as List).map((e) => Map<String, dynamic>.from(e)),
  );
});

class LifeEventsScreen extends ConsumerStatefulWidget {
  const LifeEventsScreen({super.key});

  @override
  ConsumerState<LifeEventsScreen> createState() => _LifeEventsScreenState();
}

class _LifeEventsScreenState extends ConsumerState<LifeEventsScreen> {
  String? _selectedCategory;
  final _categories = const ['ALL', 'CAREER', 'FINANCE', 'TRAVEL', 'VEHICLE', 'HOME', 'EDUCATION', 'PERSONAL'];

  void _createEventDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'CAREER';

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
              Text('New Life Event',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Event Title')),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Notes / Goal')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                items: _categories
                    .where((c) => c != 'ALL')
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setModalState(() => category = v ?? 'CAREER'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  await ref.read(dioProvider).post('/life-events', data: {
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'category': category,
                  });
                  ref.invalidate(lifeEventsProvider(_selectedCategory));
                  ref.invalidate(dashboardProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Create Life Event'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addTaskDialog(String eventId) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Checklist Task'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Task title')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await ref.read(dioProvider).post('/life-events/$eventId/tasks', data: {
                'title': ctrl.text.trim(),
                'priority': 'MEDIUM',
              });
              ref.invalidate(lifeEventsProvider(_selectedCategory));
              ref.invalidate(dashboardProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncEvents = ref.watch(lifeEventsProvider(_selectedCategory));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createEventDialog,
        icon: const Icon(LucideIcons.plus),
        label: const Text('Life Event'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final active = (cat == 'ALL' && _selectedCategory == null) || cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedCategory = cat == 'ALL' ? null : cat),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: asyncEvents.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (events) {
                if (events.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: LucideIcons.compass,
                        title: 'No life events yet',
                        subtitle: 'Track career moves, travel, home projects, or vehicle renewals.',
                        actionLabel: 'Create Life Event',
                        onAction: _createEventDialog,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(lifeEventsProvider(_selectedCategory).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
                    itemCount: events.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final ev = events[i];
                      final tasks = List<Map<String, dynamic>>.from(
                        (ev['tasks'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
                      );
                      final pct = (ev['progressPercent'] ?? 0) as int;

                      return GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                CategoryBadge(category: ev['category'] ?? 'PERSONAL'),
                                Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(ev['title'] ?? '',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            if ((ev['description'] ?? '').toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(ev['description'], style: const TextStyle(fontSize: 13, color: Colors.grey)),
                            ],
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: pct / 100.0,
                                minHeight: 7,
                                color: CategoryMeta.of(ev['category'] ?? 'PERSONAL').color,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...tasks.map((t) {
                              final done = t['status'] == 'DONE';
                              return InkWell(
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await ref.read(dioProvider).patch('/tasks/${t['id']}/toggle');
                                  ref.invalidate(lifeEventsProvider(_selectedCategory));
                                  ref.invalidate(dashboardProvider);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        done ? LucideIcons.checkSquare : LucideIcons.square,
                                        size: 18,
                                        color: done ? LifeOsColors.emerald : Colors.grey,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          t['title'] ?? '',
                                          style: TextStyle(
                                            fontSize: 13,
                                            decoration: done ? TextDecoration.lineThrough : null,
                                            color: done ? Colors.grey : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _addTaskDialog(ev['id'].toString()),
                                icon: const Icon(LucideIcons.plus, size: 15),
                                label: const Text('Add Step'),
                              ),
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
