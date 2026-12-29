import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

final dashboardProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ref.read(dioProvider).get('/dashboard');
  return Map<String, dynamic>.from(res.data);
});

class DashboardScreen extends ConsumerWidget {
  final void Function(String prompt) onAskAi;
  final VoidCallback onOpenReminders;

  const DashboardScreen({
    super.key,
    required this.onAskAi,
    required this.onOpenReminders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDash = ref.watch(dashboardProvider);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(dashboardProvider.future),
      child: asyncDash.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            EmptyStateCard(
              icon: LucideIcons.wifiOff,
              title: 'Unable to load dashboard',
              subtitle: err.toString(),
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(dashboardProvider),
            ),
          ],
        ),
        data: (data) {
          final profile = Map<String, dynamic>.from(data['profile'] ?? {});
          final stats = Map<String, dynamic>.from(data['stats'] ?? {});
          final categoryProgress = Map<String, dynamic>.from(data['categoryProgress'] ?? {});
          final tasks = List<Map<String, dynamic>>.from(
            (data['todayTasks'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
          );
          final suggestions = List<Map<String, dynamic>>.from(
            (data['suggestions'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
          );
          final achievements = List<Map<String, dynamic>>.from(
            (data['achievements'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
          );
          final expiring = List<Map<String, dynamic>>.from(
            (data['expiringDocuments'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
          );

          final rate = (stats['completionRatePercent'] ?? 0) as int;
          final streak = (profile['dailyStreak'] ?? 0) as int;
          final xp = (profile['xpPoints'] ?? 0) as int;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${(profile['fullName'] ?? 'Friend').toString().split(' ').first}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Your entire life. One intelligent space.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  StreakPill(streak: streak, xp: xp),
                ],
              ),
              const SizedBox(height: 16),

              // Hero Gradient Progress Card
              GlassCard(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6344F5), Color(0xFF22D3EE)],
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DAILY MOMENTUM',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$rate% Completed',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${stats['completedTasks'] ?? 0} of ${stats['totalTasks'] ?? 0} tasks · ${stats['activeLifeEvents'] ?? 0} active events',
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            children: [
                              _MetricChip(
                                icon: LucideIcons.bellRing,
                                label: '${stats['activeReminders'] ?? 0} Reminders',
                                onTap: onOpenReminders,
                              ),
                              _MetricChip(
                                icon: LucideIcons.fileCheck,
                                label: '${stats['totalDocuments'] ?? 0} Vault Docs',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: rate / 100.0,
                            strokeWidth: 7,
                            backgroundColor: Colors.white24,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                          Text(
                            '$rate%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),

              if (categoryProgress.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Life Area Progress',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GlassCard(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: SizedBox(
                    height: 150,
                    child: BarChart(
                      BarChartData(
                        maxY: 100,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                final keys = categoryProgress.keys.toList();
                                final idx = val.toInt();
                                if (idx < 0 || idx >= keys.length) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    keys[idx].substring(0, keys[idx].length > 4 ? 4 : keys[idx].length),
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(categoryProgress.length, (i) {
                          final entry = categoryProgress.entries.elementAt(i);
                          final color = CategoryMeta.of(entry.key).color;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: (entry.value as num).toDouble(),
                                width: 18,
                                borderRadius: BorderRadius.circular(6),
                                color: color,
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Today\'s Focus',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text('${tasks.length} items', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 10),
              if (tasks.isEmpty)
                EmptyStateCard(
                  icon: LucideIcons.checkCircle2,
                  title: 'All clear for today',
                  subtitle: 'Ask LifeOS AI to plan a checklist or add a life event.',
                  actionLabel: 'Ask AI Assistant',
                  onAction: () => onAskAi('Create a focused checklist for my top priorities today'),
                )
              else
                ...tasks.map((t) {
                  final done = t['status'] == 'DONE';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        await ref.read(dioProvider).patch('/tasks/${t['id']}/toggle');
                        ref.invalidate(dashboardProvider);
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
                            child: Text(
                              t['title'] ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: done ? TextDecoration.lineThrough : null,
                                color: done ? Colors.grey : null,
                              ),
                            ),
                          ),
                          if (t['aiGenerated'] == true)
                            const Icon(LucideIcons.sparkles, size: 15, color: LifeOsColors.cyan),
                        ],
                      ),
                    ),
                  );
                }),

              if (expiring.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Expiring Soon',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...expiring.map((doc) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.alertTriangle, color: LifeOsColors.amber, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(doc['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('Expires ${doc['expiryDate']}',
                                      style: const TextStyle(fontSize: 12, color: LifeOsColors.amber)),
                                ],
                              ),
                            ),
                            CategoryBadge(category: doc['category'] ?? 'OTHER'),
                          ],
                        ),
                      ),
                    )),
              ],

              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('AI Suggestions',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 132,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: suggestions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final s = suggestions[i];
                      return SizedBox(
                        width: 250,
                        child: GlassCard(
                          onTap: () => onAskAi(s['suggestedPrompt'] ?? ''),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(LucideIcons.sparkles, size: 16, color: LifeOsColors.primary),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      s['title'] ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                s['description'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const Text(
                                'Tap to generate plan →',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: LifeOsColors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              if (achievements.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Achievements',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: achievements
                      .map((a) => Chip(
                            avatar: const Icon(LucideIcons.award, size: 16, color: LifeOsColors.amber),
                            label: Text(a['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ))
                      .toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _MetricChip({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
