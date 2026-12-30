import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String _filter = 'ALL'; // ALL | TODO | DONE
  String _search = '';

  void _addTaskSheet() {
    final titleCtrl = TextEditingController();
    String priority = 'MEDIUM';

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
              Text('New Task', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'What needs to get done?')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: priority,
                items: const ['URGENT', 'HIGH', 'MEDIUM', 'LOW']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => setModalState(() => priority = v ?? 'MEDIUM'),
                decoration: const InputDecoration(labelText: 'Priority'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  await ref.read(lifeOsStoreProvider.notifier).createTask(titleCtrl.text.trim(), priority: priority);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    LifeOsFeedback.showSuccess(context, 'Task added');
                  }
                },
                child: const Text('Add Task'),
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
      appBar: AppBar(title: const Text('Tasks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTaskSheet,
        icon: const Icon(LucideIcons.plus),
        label: const Text('New Task'),
      ),
      body: asyncData.when(
        loading: () => const LoadingSkeletonList(),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
        ),
        data: (data) {
          final filtered = data.tasks.where((t) {
            final matchStatus = _filter == 'ALL' || t['status'] == _filter;
            final matchSearch = _search.isEmpty ||
                (t['title'] ?? '').toString().toLowerCase().contains(_search.toLowerCase());
            return matchStatus && matchSearch;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Search tasks...',
                    prefixIcon: Icon(LucideIcons.search, size: 18),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: ['ALL', 'TODO', 'DONE'].map((f) {
                    final active = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f == 'ALL' ? 'All (${data.tasks.length})' : f),
                        selected: active,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          EmptyStateCard(
                            icon: LucideIcons.listTodo,
                            title: 'No matching tasks',
                            subtitle: 'Create a task or ask LifeOS AI to generate a checklist.',
                            actionLabel: 'Add Task',
                            onAction: _addTaskSheet,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final t = filtered[i];
                          final done = t['status'] == 'DONE';
                          final dt = DateTime.tryParse(t['dueAt']?.toString() ?? '')?.toLocal();
                          final dueStr = dt != null ? DateFormat('MMM d').format(dt) : null;

                          return GlassCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            onTap: () async {
                              HapticFeedback.lightImpact();
                              await ref.read(lifeOsStoreProvider.notifier).toggleTask(t['id'].toString());
                            },
                            child: Row(
                              children: [
                                Icon(
                                  done ? LucideIcons.checkCircle2 : LucideIcons.circle,
                                  color: done ? LifeOsColors.emerald : Colors.grey,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t['title'] ?? '',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          decoration: done ? TextDecoration.lineThrough : null,
                                          color: done ? Colors.grey : null,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          PriorityPill(priority: t['priority'] ?? 'MEDIUM'),
                                          if (dueStr != null) ...[
                                            const SizedBox(width: 8),
                                            Text(dueStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          ],
                                          if (t['aiGenerated'] == true) ...[
                                            const SizedBox(width: 8),
                                            const Icon(LucideIcons.sparkles, size: 13, color: LifeOsColors.cyan),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(LucideIcons.trash2, size: 18, color: LifeOsColors.coral),
                                  onPressed: () => ref.read(lifeOsStoreProvider.notifier).deleteTask(t['id'].toString()),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
