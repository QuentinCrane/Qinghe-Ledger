part of '../deep_dive_page.dart';

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.expanded,
    required this.onToggle,
    required this.start,
    required this.end,
    required this.walletIds,
    required this.categoryIds,
    required this.tags,
    required this.sourceIds,
    required this.useNetExpense,
    required this.wallets,
    required this.categories,
    required this.allTags,
    required this.allSources,
    required this.onStartChanged,
    required this.onEndChanged,
    required this.onWalletChanged,
    required this.onCategoryChanged,
    required this.onTagChanged,
    required this.onSourceChanged,
    required this.onClearWallets,
    required this.onClearCategories,
    required this.onClearTags,
    required this.onClearSources,
    required this.onNetChanged,
    required this.onReset,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final DateTime start;
  final DateTime end;
  final Set<String> walletIds;
  final Set<String> categoryIds;
  final Set<String> tags;
  final Set<String> sourceIds;
  final bool useNetExpense;
  final List<Wallet> wallets;
  final List<Category> categories;
  final List<String> allTags;
  final List<String> allSources;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;
  final ValueChanged<String> onWalletChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onTagChanged;
  final ValueChanged<String> onSourceChanged;
  final VoidCallback onClearWallets;
  final VoidCallback onClearCategories;
  final VoidCallback onClearTags;
  final VoidCallback onClearSources;
  final ValueChanged<bool> onNetChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selectedCount =
        walletIds.length + categoryIds.length + tags.length + sourceIds.length;
    return GlassPanel(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  QingheIcons.filter_alt_outlined,
                  size: 17,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '筛选条件',
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (selectedCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '已选 $selectedCount',
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              IconButton(
                tooltip: '重置筛选',
                visualDensity: VisualDensity.compact,
                onPressed: onReset,
                icon: const Icon(QingheIcons.restart_alt_rounded, size: 18),
              ),
              const InfoIconButton(
                title: '分析范围与口径',
                message:
                    '时间、钱包、分类、标签和来源会共同限制高级分析的数据范围。净支出会扣除已到账报销与退款，原始支出保留消费发生时的完整金额。',
                iconSize: 14,
              ),
              IconButton(
                tooltip: expanded ? '收起筛选' : '展开筛选',
                visualDensity: VisualDensity.compact,
                onPressed: onToggle,
                icon: AnimatedRotation(
                  turns: expanded ? .5 : 0,
                  duration: QingheMotion.resolve(
                    context,
                    QingheMotion.small,
                  ),
                  child: const Icon(QingheIcons.chevron_down, size: 18),
                ),
              ),
            ],
          ),
          QingheAnimatedPresence(
            visible: !expanded,
            duration: QingheMotion.small,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(38, 2, 4, 2),
                child: Text(
                  '${_date(start)} — ${_date(end)} · '
                  '${useNetExpense ? '净支出' : '原始支出'}'
                  '${selectedCount == 0 ? ' · 全部数据' : ' · 已选 $selectedCount 项'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.3,
                      ),
                ),
              ),
            ),
          ),
          QingheAnimatedPresence(
            visible: expanded,
            child: Column(
              children: [
              const SizedBox(height: 7),
              _CompactDateRangeRow(
                start: start,
                end: end,
                onStartChanged: onStartChanged,
                onEndChanged: onEndChanged,
              ),
              const SizedBox(height: 6),
              _CompactChoiceRow(
                title: '口径',
                children: [
                  _CompactChoiceChip(
                    label: '净支出',
                    selected: useNetExpense,
                    onTap: () => onNetChanged(true),
                  ),
                  _CompactChoiceChip(
                    label: '原始支出',
                    selected: !useNetExpense,
                    onTap: () => onNetChanged(false),
                  ),
                ],
              ),
              _FilterWrap(
                title: '钱包',
                values: wallets.map((wallet) => (wallet.id, wallet.name)).toList(),
                selected: walletIds,
                onChanged: onWalletChanged,
                onClear: onClearWallets,
              ),
              _FilterWrap(
                title: '分类',
                values: categories
                    .map((category) => (category.id, category.name))
                    .toList(),
                selected: categoryIds,
                onChanged: onCategoryChanged,
                onClear: onClearCategories,
              ),
              _FilterWrap(
                title: '标签',
                values: allTags.map((tag) => (tag, tag)).toList(),
                selected: tags,
                onChanged: onTagChanged,
                onClear: onClearTags,
              ),
              _FilterWrap(
                title: '来源',
                values: allSources
                    .map((source) => (source, _sourceLabel(source)))
                    .toList(),
                selected: sourceIds,
                onChanged: onSourceChanged,
                onClear: onClearSources,
                bottomPadding: 0,
              ),

              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _sourceLabel(String source) => switch (source) {
        'wechat' => '微信',
        'alipay' => '支付宝',
        'manual' => '手动',
        _ => source,
      };
}

class _CompactDateRangeRow extends StatelessWidget {
  const _CompactDateRangeRow({
    required this.start,
    required this.end,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final DateTime start;
  final DateTime end;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _pickRange(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Icon(QingheIcons.calendar, size: 16, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                '时间',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${_date(start)} — ${_date(end)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Icon(QingheIcons.chevron_right, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickRange(BuildContext context) async {
    final pickedStart = await showQingheDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(2000),
      lastDate: end,
      title: '选择开始日期',
    );
    if (pickedStart == null || !context.mounted) return;
    final initialEnd = end.isBefore(pickedStart) ? pickedStart : end;
    final pickedEnd = await showQingheDatePicker(
      context: context,
      initialDate: initialEnd,
      firstDate: pickedStart,
      lastDate: DateTime(2100),
      title: '选择结束日期',
    );
    if (pickedEnd == null) return;
    onStartChanged(pickedStart);
    onEndChanged(DateTime(
      pickedEnd.year,
      pickedEnd.month,
      pickedEnd.day,
      23,
      59,
      59,
      999,
    ));
  }
}

class _CompactChoiceRow extends StatelessWidget {
  const _CompactChoiceRow({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _CompactChoiceChip extends StatelessWidget {
  const _CompactChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: AnimatedContainer(
        duration: QingheMotion.resolve(context, QingheMotion.small),
        curve: QingheMotion.emphasized,
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: .10)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: AnimatedDefaultTextStyle(
                duration: QingheMotion.resolve(context, QingheMotion.small),
                curve: QingheMotion.emphasized,
                style: TextStyle(
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  fontSize: 11.2,
                  height: 1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterWrap extends StatelessWidget {
  const _FilterWrap({
    required this.title,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.onClear,
    this.bottomPadding = 5,
  });

  final String title;
  final List<(String, String)> values;
  final Set<String> selected;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CompactFilterChip(
                    label: '全部',
                    selected: selected.isEmpty,
                    onTap: selected.isEmpty ? null : onClear,
                  ),
                  for (final value in values)
                    _CompactFilterChip(
                      label: value.$2,
                      selected: selected.contains(value.$1),
                      onTap: () => onChanged(value.$1),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactFilterChip extends StatelessWidget {
  const _CompactFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: AnimatedContainer(
        duration: QingheMotion.resolve(context, QingheMotion.small),
        curve: QingheMotion.emphasized,
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: .11)
              : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: AnimatedDefaultTextStyle(
                  duration: QingheMotion.resolve(context, QingheMotion.small),
                  curve: QingheMotion.emphasized,
                  style: TextStyle(
                    color: selected
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                    fontSize: 11,
                    height: 1,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                  child: Text(label, maxLines: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
