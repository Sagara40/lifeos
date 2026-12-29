import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../theme/lifeos_theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final LinearGradient? gradient;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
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
          color: isDark ? LifeOsColors.darkBorder : LifeOsColors.lightBorder,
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
  const CategoryMeta(this.color, this.icon);

  static CategoryMeta of(String category) {
    switch (category.toUpperCase()) {
      case 'CAREER':
        return const CategoryMeta(Color(0xFF7C5CFF), LucideIcons.briefcase);
      case 'FINANCE':
      case 'INSURANCE':
        return const CategoryMeta(Color(0xFF10B981), LucideIcons.wallet);
      case 'EDUCATION':
        return const CategoryMeta(Color(0xFF3B82F6), LucideIcons.graduationCap);
      case 'TRAVEL':
        return const CategoryMeta(Color(0xFF22D3EE), LucideIcons.plane);
      case 'VEHICLE':
        return const CategoryMeta(Color(0xFFF59E0B), LucideIcons.car);
      case 'HOME':
        return const CategoryMeta(Color(0xFFEC4899), LucideIcons.home);
      case 'HEALTH':
      case 'MEDICAL':
        return const CategoryMeta(Color(0xFFEF4444), LucideIcons.heartPulse);
      case 'IDENTITY':
        return const CategoryMeta(Color(0xFF8B5CF6), LucideIcons.shieldCheck);
      default:
        return const CategoryMeta(Color(0xFF64748B), LucideIcons.sparkles);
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

class StreakPill extends StatelessWidget {
  final int streak;
  final int xp;
  const StreakPill({super.key, required this.streak, required this.xp});

  @override
  Widget build(BuildContext context) {
    return Container(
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
