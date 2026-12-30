import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class MyLifeScreen extends ConsumerWidget {
  final void Function(String category) onOpenCategoryEvents;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenVault;

  const MyLifeScreen({
    super.key,
    required this.onOpenCategoryEvents,
    required this.onOpenTasks,
    required this.onOpenVault,
  });

  static const _domains = [
    'CAREER',
    'FINANCE',
    'TRAVEL',
    'VEHICLE',
    'HOME',
    'EDUCATION',
    'HEALTH',
    'PERSONAL',
  ];

  void _addGoalSheet(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '100');
    final unitCtrl = TextEditingController(text: '%');
    String category = 'FINANCE';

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
              Text('New Goal', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Goal Title')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                items: _domains.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setModalState(() => category = v ?? 'FINANCE'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: targetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Target Value'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(labelText: 'Unit (%, km, etc.)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final target = double.tryParse(targetCtrl.text.trim()) ?? 100.0;
                  await ref.read(lifeOsStoreProvider.notifier).createGoal(
                        titleCtrl.text.trim(),
                        category,
                        target > 0 ? target : 100.0,
                        unitCtrl.text.trim().isEmpty ? '%' : unitCtrl.text.trim(),
                      );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    LifeOsFeedback.showSuccess(context, 'Goal created');
                  }
                },
                child: const Text('Create Goal'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(lifeOsStoreProvider);

    return asyncData.when(
      loading: () => const LoadingSkeletonList(),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
      ),
      data: (data) {
        final catProgress = data.categoryProgress;
        return RefreshIndicator(
          onRefresh: () => ref.read(lifeOsStoreProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            children: [
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Life Balance',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                            Text(
                                '${data.lifeEvents.length} events · ${data.tasks.length} tasks · ${data.goals.length} goals',
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        TextButton(onPressed: onOpenTasks, child: const Text('All Tasks →')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (catProgress.isNotEmpty)
                      SizedBox(
                        height: 160,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 36,
                            sections: catProgress.entries.map((entry) {
                              final meta = CategoryMeta.of(entry.key);
                              final val = entry.value == 0 ? 12.0 : entry.value.toDouble();
                              return PieChartSectionData(
                                color: meta.color,
                                value: val,
                                radius: 42,
                                showTitle: entry.value > 0,
                                title: '${entry.value}%',
                                titleStyle: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Goals & Progress',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  TextButton.icon(
                    onPressed: () => _addGoalSheet(context, ref),
                    icon: const Icon(LucideIcons.plus, size: 15),
                    label: const Text('New Goal'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (data.goals.isEmpty)
                EmptyStateCard(
                  icon: LucideIcons.award,
                  title: 'No goals set yet',
                  subtitle: 'Set measurable career, finance, or health goals and track progress.',
                  actionLabel: 'Create Goal',
                  onAction: () => _addGoalSheet(context, ref),
                )
              else
                ...data.goals.map((g) {
                  final pct = (g['progressPercent'] ?? 0) as int;
                  final meta = CategoryMeta.of(g['category'] ?? 'PERSONAL');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CategoryBadge(category: g['category'] ?? 'PERSONAL'),
                              const Spacer(),
                              Text(
                                '${g['currentValue']}/${g['targetValue']} ${g['unit'] ?? '%'}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              IconButton(
                                icon: const Icon(LucideIcons.trash2, size: 16, color: LifeOsColors.coral),
                                onPressed: () => ref.read(lifeOsStoreProvider.notifier).deleteGoal(g['id'].toString()),
                              ),
                            ],
                          ),
                          Text(g['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: pct / 100.0,
                                    minHeight: 7,
                                    backgroundColor: meta.color.withValues(alpha: 0.16),
                                    color: meta.color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              TextButton(
                                onPressed: () => ref.read(lifeOsStoreProvider.notifier).incrementGoal(g['id'].toString(), 10),
                                child: const Text('+10'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 18),
              Text('Life Domains', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.08,
                ),
                itemCount: _domains.length,
                itemBuilder: (context, i) {
                  final domain = _domains[i];
                  final meta = CategoryMeta.of(domain);
                  final evCount = data.lifeEvents.where((e) => (e['category'] ?? '').toString().toUpperCase() == domain).length;
                  final docCount = data.documents.where((d) => (d['category'] ?? '').toString().toUpperCase() == domain).length;
                  final pct = catProgress[domain] ?? 0;

                  return GlassCard(
                    onTap: () => onOpenCategoryEvents(domain),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: meta.color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(meta.icon, size: 20, color: meta.color),
                            ),
                            Text('$pct%', style: TextStyle(fontWeight: FontWeight.w800, color: meta.color)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(meta.label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(
                              '$evCount ${evCount == 1 ? 'event' : 'events'} · $docCount ${docCount == 1 ? 'doc' : 'docs'}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: pct / 100.0,
                            minHeight: 5,
                            backgroundColor: meta.color.withValues(alpha: 0.16),
                            color: meta.color,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              GlassCard(
                onTap: onOpenVault,
                child: const Row(
                  children: [
                    Icon(LucideIcons.folderLock, color: Color(0xFF8B5CF6)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Secure Document Vault', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text('IDs, insurance, vehicle & travel records', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, color: Colors.grey),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
