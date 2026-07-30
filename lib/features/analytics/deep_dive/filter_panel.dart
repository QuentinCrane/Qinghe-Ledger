part of '../deep_dive_page.dart';

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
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
    required this.onNetChanged,
    required this.onReset,
  });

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
  final ValueChanged<bool> onNetChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final selectedCount =
        walletIds.length + categoryIds.length + tags.length + sourceIds.length;
    final dateLabel = '${_date(start)} — ${_date(end)}';
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 0),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        title: const Text(
          '筛选范围',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
        ),
        subtitle: Text(
          '$dateLabel · ${useNetExpense ? '净支出' : '原始支出'}'
          '${selectedCount == 0 ? '' : ' · $selectedCount 个筛选'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoIconButton(
              title: '分析范围与口径',
              message:
                  '日期决定分析区间；净支出会扣除报销和平台退款，原始支出保留消费发生时的完整金额。钱包、分类、标签与来源可以多选。',
              iconSize: 13,
            ),
            SizedBox(width: 6),
            Icon(QingheIcons.chevron_down, size: 16),
          ],
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _DateButton(
                  label: '开始',
                  value: start,
                  onChanged: onStartChanged,
                  firstDate: DateTime(2000),
                  lastDate: end,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateButton(
                  label: '结束',
                  value: end,
                  onChanged: onEndChanged,
                  firstDate: start,
                  lastDate: DateTime(2100),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '工作台沿用分析页顶部选择的时间范围；需要精确调整时，可直接修改上方开始和结束日期。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.35,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('净支出')),
              ButtonSegment(value: false, label: Text('原始支出')),
            ],
            selected: {useNetExpense},
            onSelectionChanged: (values) => onNetChanged(values.first),
          ),
          const SizedBox(height: 8),
          _FilterWrap(
            title: '钱包',
            values: wallets.map((wallet) => (wallet.id, wallet.name)).toList(),
            selected: walletIds,
            onChanged: onWalletChanged,
          ),
          _FilterWrap(
            title: '分类',
            values: categories
                .map((category) => (category.id, category.name))
                .toList(),
            selected: categoryIds,
            onChanged: onCategoryChanged,
          ),
          _FilterWrap(
            title: '来源',
            values: allSources
                .map((source) => (source, _sourceLabel(source)))
                .toList(),
            selected: sourceIds,
            onChanged: onSourceChanged,
          ),
          _FilterWrap(
            title: '标签',
            values: allTags.map((tag) => (tag, tag)).toList(),
            selected: tags,
            onChanged: onTagChanged,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(QingheIcons.restart_alt_rounded, size: 17),
              label: const Text('重置全部筛选'),
            ),
          ),
        ],
      ),
    );
  }

  static String _sourceLabel(String source) => switch (source) {
        'wechat' => '微信支付',
        'alipay' => '支付宝',
        'manual' => '手动记账',
        _ => source,
      };
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        final picked = await showQingheDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate,
          lastDate: lastDate,
          title: label,
        );
        if (picked != null) onChanged(picked);
      },
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        children: [
          const Icon(QingheIcons.calendar, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _date(value),
                    maxLines: 1,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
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
  });

  final String title;
  final List<(String, String)> values;
  final Set<String> selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (selected.isNotEmpty)
                Text(
                  '${selected.length}项',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: values.map((value) {
                final isSelected = selected.contains(value.$1);
                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: FilterChip(
                    selected: isSelected,
                    showCheckmark: false,
                    label: Text(value.$2),
                    onSelected: (_) => onChanged(value.$1),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
