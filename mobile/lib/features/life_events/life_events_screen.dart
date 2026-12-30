import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class LifeEventsScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  const LifeEventsScreen({super.key, this.initialCategory});

  @override
  ConsumerState<LifeEventsScreen> createState() => _LifeEventsScreenState();
}

class _LifeEventsScreenState extends ConsumerState<LifeEventsScreen> {
  String? _selectedCategory;
  final _categories = const ['ALL', 'CAREER', 'FINANCE', 'TRAVEL', 'VEHICLE', 'HOME', 'EDUCATION', 'HEALTH', 'PERSONAL'];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  void didUpdateWidget(covariant LifeEventsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != oldWidget.initialCategory) {
      setState(() => _selectedCategory = widget.initialCategory);
    }
  }

  void _createEventDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = _selectedCategory ?? 'CAREER';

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
                  await ref.read(lifeOsStoreProvider.notifier).createLifeEvent(
                        titleCtrl.text.trim(),
                        descCtrl.text.trim(),
                        category,
                      );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    LifeOsFeedback.showSuccess(context, 'Life event created');
                  }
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
        title: const Text('Add Checklist Step'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Step title')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              await ref.read(lifeOsStoreProvider.notifier).createTask(
                    ctrl.text.trim(),
                    lifeEventId: eventId,
                  );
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
    final asyncData = ref.watch(lifeOsStoreProvider);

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
            child: asyncData.when(
              loading: () => const LoadingSkeletonList(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
              ),
              data: (data) {
                final events = data.lifeEvents.where((ev) {
                  return _selectedCategory == null ||
                      (ev['category'] ?? '').toString().toUpperCase() == _selectedCategory;
                }).toList();

                if (events.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: LucideIcons.compass,
                        title: 'No life events here',
                        subtitle: 'Track career moves, travel, home projects, or vehicle renewals.',
                        actionLabel: 'Create Life Event',
                        onAction: _createEventDialog,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(lifeOsStoreProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
                    itemCount: events.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final ev = events[i];
                      final evId = ev['id'].toString();
                      final tasks = data.tasks.where((t) => t['lifeEventId'] == evId).toList();
                      final pct = (ev['progressPercent'] ?? 0) as int;

                      return GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                CategoryBadge(category: ev['category'] ?? 'PERSONAL'),
                                Row(
                                  children: [
                                    Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w800)),
                                    IconButton(
                                      tooltip: 'Delete Event',
                                      icon: const Icon(LucideIcons.trash2, size: 17, color: LifeOsColors.coral),
                                      onPressed: () =>
                                          ref.read(lifeOsStoreProvider.notifier).deleteLifeEvent(evId),
                                    ),
                                  ],
                                ),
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
                                backgroundColor: CategoryMeta.of(ev['category'] ?? 'PERSONAL').color.withValues(alpha: 0.16),
                                color: CategoryMeta.of(ev['category'] ?? 'PERSONAL').color,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...tasks.map((t) {
                              final done = t['status'] == 'DONE';
                              return InkWell(
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await ref.read(lifeOsStoreProvider.notifier).toggleTask(t['id'].toString());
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
                                onPressed: () => _addTaskDialog(evId),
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
