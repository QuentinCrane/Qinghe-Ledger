import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/qinghe_icons.dart';
import '../core/qinghe_motion.dart';
import '../models/entities.dart';

class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: child,
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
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
    final content = RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            color: dark
                ? scheme.surfaceContainerLow.withValues(alpha: .96)
                : scheme.surface.withValues(alpha: .97),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: dark ? .34 : .5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .10 : .025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

class AnimatedMetricIcon extends StatelessWidget {
  const AnimatedMetricIcon({
    super.key,
    required this.icon,
    this.color,
    this.size = 20,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return Icon(icon, color: color, size: size);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: .78, end: 1),
      duration: QingheMotion.small,
      curve: QingheMotion.enter,
      builder: (context, value, child) => Transform.scale(
        scale: value,
        child: Opacity(opacity: value.clamp(0, 1).toDouble(), child: child),
      ),
      child: Icon(icon, color: color, size: size),
    );
  }
}

class InfoIconButton extends StatelessWidget {
  const InfoIconButton({
    super.key,
    required this.title,
    required this.message,
    this.iconSize = 15,
    this.tooltip = '查看说明',
  });

  final String title;
  final String message;
  final double iconSize;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        radius: 20,
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          backgroundColor: scheme.surface,
          builder: (sheetContext) => SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          QingheIcons.info,
                          size: 18,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    style: Theme.of(sheetContext)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(height: 1.55),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: scheme.outlineVariant),
            color: scheme.surfaceContainerLow,
          ),
          alignment: Alignment.center,
          child: Icon(
            QingheIcons.info,
            size: iconSize,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class CompactSectionTitle extends StatelessWidget {
  const CompactSectionTitle({
    super.key,
    required this.title,
    this.infoTitle,
    this.infoMessage,
    this.trailing,
  });

  final String title;
  final String? infoTitle;
  final String? infoMessage;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        if (infoTitle != null && infoMessage != null) ...[
          InfoIconButton(title: infoTitle!, message: infoMessage!),
          const SizedBox(width: 6),
        ],
        if (trailing != null) trailing!,
      ],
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
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(action!),
            ),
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
    this.size,
  });

  final int cents;
  final TextStyle? style;
  final bool signed;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final resolvedStyle = style ??
        Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              fontSize: size,
            );
    return QingheAnimatedMoney(
      cents: cents,
      signed: signed,
      formatter: (value, useSigned) =>
          '${useSigned && value > 0 ? '+' : ''}${moneyText(value)}',
      style: resolvedStyle,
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
            child: AnimatedMetricIcon(
              icon: resolvedColor == QingheColors.income
                  ? QingheIcons.income
                  : icon,
              color: resolvedColor,
              size: 19,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: QingheMotion.resolve(context, QingheMotion.section),
            child: Text(
              value,
              key: ValueKey(value),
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
    final neutral = entry.excludeFromAnalytics;
    final income = entry.type == EntryType.income && !neutral;
    final refund = entry.isRefund && !neutral;
    final color = neutral
        ? Theme.of(context).colorScheme.outline
        : income
            ? QingheColors.income
            : QingheColors.danger;
    final reimbursementRemaining =
        (entry.reimbursementExpected - entry.reimbursedAmount)
            .clamp(0, 1 << 62);
    final reimbursementLabel = entry.reimbursementExpected > 0
        ? ' · 待报销 ${moneyText(reimbursementRemaining.toInt())}'
        : '';
    final refundLabel =
        entry.type == EntryType.expense && entry.refundedAmount > 0
            ? ' · 已退款 ${moneyText(entry.refundedAmount)}'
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
            neutral
                ? QingheIcons.transfer
                : refund
                    ? QingheIcons.undo
                    : income
                        ? QingheIcons.income
                        : QingheIcons.arrow_upward_rounded,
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
          '${neutral ? ' · 不计收支' : ''}'
          '$reimbursementLabel'
          '$refundLabel',
        ),
        trailing: MoneyText(
          neutral ? entry.amount : (income ? entry.amount : -entry.amount),
          signed: !neutral,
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
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: .65),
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
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: value.clamp(0, 1).toDouble(),
      ),
      duration: QingheMotion.resolve(context, QingheMotion.data),
      curve: QingheMotion.enter,
      builder: (context, animatedValue, _) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: animatedValue,
          minHeight: 9,
          backgroundColor:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          color: color ?? Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

IconData iconFromName(String name) => QingheIconCatalog.fromStoredName(name);

class QingheSelectOption<T> {
  const QingheSelectOption({
    required this.value,
    required this.label,
    this.icon,
    this.subtitle,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? subtitle;
}

class QingheSelectField<T> extends StatelessWidget {
  const QingheSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.leading,
    this.hintText = '请选择',
    this.sheetTitle,
  });

  final String label;
  final T? value;
  final List<QingheSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final IconData? leading;
  final String hintText;
  final String? sheetTitle;

  @override
  Widget build(BuildContext context) {
    QingheSelectOption<T>? selected;
    for (final option in options) {
      if (option.value == value) {
        selected = option;
        break;
      }
    }
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: '$label，${selected?.label ?? hintText}',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: options.isEmpty ? null : () => _open(context),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .48),
            ),
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                Icon(leading, size: 20, color: scheme.onSurfaceVariant),
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 2),
                    Text(
                      selected?.label ?? hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(QingheIcons.chevron_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final selected = await showModalBottomSheet<QingheSelectOption<T>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return FractionallySizedBox(
          heightFactor: options.length > 6 ? .72 : null,
          child: Material(
            color: scheme.surface,
            clipBehavior: Clip.antiAlias,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize:
                    options.length > 6 ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            sheetTitle ?? label,
                            style: Theme.of(sheetContext)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        IconButton(
                          tooltip: '关闭',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(QingheIcons.close),
                        ),
                      ],
                    ),
                  ),
                  if (options.length > 6)
                    Expanded(
                        child: _QingheSelectList<T>(
                            options: options, value: value))
                  else
                    _QingheSelectList<T>(
                      options: options,
                      value: value,
                      shrinkWrap: true,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (selected != null) onChanged(selected.value);
  }
}

class _QingheSelectList<T> extends StatelessWidget {
  const _QingheSelectList({
    required this.options,
    required this.value,
    this.shrinkWrap = false,
  });

  final List<QingheSelectOption<T>> options;
  final T? value;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      itemCount: options.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final option = options[index];
        final isSelected = option.value == value;
        return Material(
          color: isSelected
              ? scheme.primaryContainer.withValues(alpha: .72)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            leading: option.icon == null ? null : Icon(option.icon),
            title: Text(
              option.label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
            subtitle: option.subtitle == null ? null : Text(option.subtitle!),
            trailing: isSelected ? const Icon(QingheIcons.check) : null,
            onTap: () => Navigator.pop(context, option),
          ),
        );
      },
    );
  }
}

Future<T?> showQingheFormSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
  double heightFactor = .88,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: heightFactor,
      child: Material(
        color: Theme.of(sheetContext).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(sheetContext).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(sheetContext)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(QingheIcons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: builder(sheetContext)),
          ],
        ),
      ),
    ),
  );
}
