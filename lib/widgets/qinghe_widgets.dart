import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/qinghe_icons.dart';
import '../models/entities.dart';
import '../state/ledger_scope.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            dark
                ? const Color(0xFF101A17)
                : scheme.surface,
            scheme.primaryContainer.withValues(alpha: dark ? .10 : .22),
            scheme.surface,
          ],
          stops: const [0, .42, 1],
        ),
      ),
      child: child,
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.blur = 0,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double blur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final decoration = BoxDecoration(
      color: dark
          ? scheme.surfaceContainerHigh.withValues(alpha: .96)
          : Colors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: .52),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? .10 : .035),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    );

    if (onTap == null) {
      return RepaintBoundary(
        child: Container(
          padding: padding,
          decoration: decoration,
          child: child,
        ),
      );
    }

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: decoration,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText(
    this.cents, {
    super.key,
    this.style,
    this.signed = false,
  });

  final int cents;
  final TextStyle? style;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final prefix = signed && cents > 0 ? '+' : '';
    return Text(
      '$prefix${moneyText(cents)}',
      style: style ??
          Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
    );
  }
}

class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText(
    this.cents, {
    super.key,
    this.style,
    this.signed = false,
    this.duration = const Duration(milliseconds: 520),
  });

  final int cents;
  final TextStyle? style;
  final bool signed;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = LedgerScope.of(context).reducedMotion;
    if (reducedMotion) {
      return MoneyText(cents, style: style, signed: signed);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: cents.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final rounded = value.round();
        final prefix = signed && rounded > 0 ? '+' : '';
        return Text(
          '$prefix${moneyText(rounded)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style ??
              Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
        );
      },
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;
    return GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: resolvedColor.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: .78, end: 1),
              duration: LedgerScope.of(context).reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) => Transform.scale(
                scale: scale,
                child: child,
              ),
              child: Icon(
                resolvedColor == QingheColors.income
                    ? QingheIcons.income
                    : icon,
                color: resolvedColor,
                size: 19,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: LedgerScope.of(context).reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 440),
            curve: Curves.easeOutCubic,
            builder: (context, opacity, child) => Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, 5 * (1 - opacity)),
                child: child,
              ),
            ),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.categoryName,
    required this.walletName,
    this.onTap,
    this.onDelete,
  });

  final LedgerEntry entry;
  final String categoryName;
  final String walletName;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final income = entry.type == EntryType.income;
    final color = income ? QingheColors.income : QingheColors.danger;
    final reimbursementRemaining =
        (entry.reimbursementExpected - entry.reimbursedAmount).clamp(0, 1 << 62);
    final reimbursementLabel = entry.reimbursementExpected > 0
        ? ' · 待报销 ${moneyText(reimbursementRemaining.toInt())}'
        : '';
    final sourceLabel = switch (entry.source) {
      'wechat' => '微信',
      'alipay' => '支付宝',
      _ => null,
    };

    return Dismissible(
      key: ValueKey(entry.id),
      direction: onDelete == null
          ? DismissDirection.none
          : DismissDirection.endToStart,
      confirmDismiss: (_) => showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('删除这笔记录？'),
          content: const Text('钱包、预算与报销联动会一并回滚。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('删除'),
            ),
          ],
        ),
      ),
      onDismissed: (_) => onDelete?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: QingheColors.danger,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(QingheIcons.delete, color: Colors.white),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          child: Icon(
            income ? QingheIcons.income : QingheIcons.arrow_upward_rounded,
            color: color,
          ),
        ),
        title: Text(
          entry.description.isEmpty ? categoryName : entry.description,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '$categoryName · $walletName · '
          '${entry.date.month}/${entry.date.day}'
          '${sourceLabel == null ? '' : ' · $sourceLabel'}'
          '$reimbursementLabel',
        ),
        trailing: MoneyText(
          income ? entry.amount : -entry.amount,
          signed: true,
          style: TextStyle(fontWeight: FontWeight.w800, color: color),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 54,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: .65),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.color});

  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = LedgerScope.of(context).reducedMotion;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: reducedMotion ? Duration.zero : const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: animatedValue,
          minHeight: 9,
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          color: color ?? Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

IconData iconFromName(String name) => QingheIconCatalog.fromStoredName(name);
