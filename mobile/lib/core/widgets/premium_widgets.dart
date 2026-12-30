import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/lifeos_icons.dart';
import '../theme/lifeos_theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final LinearGradient? gradient;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = Container(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? (isDark ? LifeOsColors.darkCard : LifeOsColors.lightSurface)
            : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor ??
              (gradient != null
                  ? Colors.white.withValues(alpha: 0.14)
                  : (isDark ? LifeOsColors.darkBorder : LifeOsColors.lightBorder)),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        child: card,
      ),
    );
  }
}

class CategoryMeta {
  final Color color;
  final IconData icon;
  final String label;
  const CategoryMeta(this.color, this.icon, this.label);

  static CategoryMeta of(String category) {
    switch (category.toUpperCase()) {
      case 'CAREER':
        return const CategoryMeta(Color(0xFF7C5CFF), LucideIcons.briefcase, 'Career');
      case 'FINANCE':
      case 'INSURANCE':
        return const CategoryMeta(Color(0xFF10B981), LucideIcons.wallet, 'Finance');
      case 'EDUCATION':
        return const CategoryMeta(Color(0xFF3B82F6), LucideIcons.graduationCap, 'Education');
      case 'TRAVEL':
        return const CategoryMeta(Color(0xFF22D3EE), LucideIcons.plane, 'Travel');
      case 'VEHICLE':
        return const CategoryMeta(Color(0xFFF59E0B), LucideIcons.car, 'Vehicle');
      case 'HOME':
        return const CategoryMeta(Color(0xFFEC4899), LucideIcons.home, 'Home');
      case 'HEALTH':
      case 'MEDICAL':
        return const CategoryMeta(Color(0xFFEF4444), LucideIcons.heartPulse, 'Health');
      case 'IDENTITY':
        return const CategoryMeta(Color(0xFF8B5CF6), LucideIcons.shieldCheck, 'Identity');
      default:
        return const CategoryMeta(Color(0xFF64748B), LucideIcons.sparkles, 'Personal');
    }
  }
}

class CategoryBadge extends StatelessWidget {
  final String category;
  const CategoryBadge({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final meta = CategoryMeta.of(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: meta.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(meta.icon, size: 13, color: meta.color),
          const SizedBox(width: 5),
          Text(
            category.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: meta.color,
            ),
          ),
        ],
      ),
    );
  }
}

class PriorityPill extends StatelessWidget {
  final String priority;
  const PriorityPill({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final p = priority.toUpperCase();
    final Color color = switch (p) {
      'URGENT' => LifeOsColors.coral,
      'HIGH' => LifeOsColors.amber,
      'MEDIUM' => LifeOsColors.primary,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        p,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

class StreakPill extends StatelessWidget {
  final int streak;
  final int xp;
  final VoidCallback? onTap;
  const StreakPill({super.key, required this.streak, required this.xp, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.flame, size: 15, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              '${streak}d · $xp XP',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: LifeOsColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: LifeOsColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(LucideIcons.plus, size: 16),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class ErrorStateCard extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const ErrorStateCard({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: LifeOsColors.coral.withValues(alpha: 0.4),
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.wifiOff, size: 32, color: LifeOsColors.coral),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(LucideIcons.refresh, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class LoadingSkeletonList extends StatelessWidget {
  final int count;
  const LoadingSkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05);
    return ListView.separated(
      padding: const EdgeInsets.all(18),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 14, width: 100, decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6))),
            const SizedBox(height: 10),
            Container(height: 18, width: double.infinity, decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6))),
            const SizedBox(height: 8),
            Container(height: 12, width: 180, decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6))),
          ],
        ),
      ),
    );
  }
}

class LifeOsFeedback {
  static void showSuccess(BuildContext context, String message) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeOsColors.emerald,
        content: Row(
          children: [
            const Icon(LucideIcons.checkCircle2, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
    );
  }

  static void showError(BuildContext context, String message) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LifeOsColors.coral,
        content: Row(
          children: [
            const Icon(LucideIcons.alertTriangle, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
    );
  }
}
