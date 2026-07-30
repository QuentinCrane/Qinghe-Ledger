part of '../analytics_detail_page.dart';

class _PremiumSectionTitle extends StatelessWidget {
  const _PremiumSectionTitle({
    required this.title,
    this.trailing,
    this.top = 9,
  });

  final String title;
  final Widget? trailing;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, top, 2, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 16.6,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.2,
                  ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _PremiumHero extends StatelessWidget {
  const _PremiumHero({
    required this.eyebrow,
    required this.amount,
    required this.period,
    required this.color,
    required this.icon,
    this.subtitle,
  });

  final String eyebrow;
  final String amount;
  final String period;
  final Color color;
  final IconData icon;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(12, 10, 11, 10),
      backgroundColor: Color.alphaBlend(
        color.withValues(alpha: .035),
        scheme.surfaceContainerLowest,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.6,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 28.0,
                    height: .98,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.75,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      period,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.2,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 23),
          ),
        ],
      ),
    );
  }
}

class _PremiumMetricGrid extends StatelessWidget {
  const _PremiumMetricGrid({required this.items});

  final List<_PremiumMetricData> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.58,
      ),
      itemBuilder: (context, index) => _PremiumMetricTile(data: items[index]),
    );
  }
}

class _PremiumMetricData {
  const _PremiumMetricData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.note,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? note;
}

class _PremiumMetricTile extends StatelessWidget {
  const _PremiumMetricTile({required this.data});

  final _PremiumMetricData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(12, 10, 11, 10),
      showShadow: false,
      backgroundColor: Color.alphaBlend(
        data.color.withValues(alpha: .03),
        scheme.surfaceContainerLowest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, size: 18, color: data.color),
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: const TextStyle(
                fontSize: 21.0,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -.25,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12.8,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (data.note != null)
                Text(
                  data.note!,
                  style: TextStyle(
                    color: data.color,
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumNotice extends StatelessWidget {
  const _PremiumNotice({
    required this.title,
    required this.message,
    required this.color,
    this.icon = QingheIcons.leaf,
  });

  final String title;
  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: .07),
          scheme.surfaceContainerLowest,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.2,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.1,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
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

class _PremiumLegend extends StatelessWidget {
  const _PremiumLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.3,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PremiumEntryList extends StatelessWidget {
  const _PremiumEntryList({required this.entries, required this.store});

  final List<LedgerEntry> entries;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const EmptyState(
        icon: QingheIcons.transactions,
        title: '当前周期暂无流水',
        message: '切换统计周期后再查看。',
      );
    }
    return AnalyticsSurfaceCard(
      padding: EdgeInsets.zero,
      radius: 17,
      child: Column(
        children: [
          for (var index = 0; index < min(8, entries.length); index++) ...[
            _PremiumEntryRow(entry: entries[index], store: store),
            if (index < min(8, entries.length) - 1)
              Divider(
                height: 1,
                indent: 47,
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: .42),
              ),
          ],
        ],
      ),
    );
  }
}

class _PremiumEntryRow extends StatelessWidget {
  const _PremiumEntryRow({required this.entry, required this.store});

  final LedgerEntry entry;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final income = entry.type == EntryType.income && !entry.isRefund;
    final color = income ? AnalyticsPalette.income : AnalyticsPalette.expense;
    final category = store.categoryById(entry.categoryId)?.name ?? '未分类';
    final title = entry.counterparty?.trim().isNotEmpty == true
        ? entry.counterparty!.trim()
        : entry.description.trim().isNotEmpty
            ? entry.description.trim()
            : category;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        QinghePageRoute(
          builder: (_) => EntryEditorPage(existing: entry),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              income ? QingheIcons.income : QingheIcons.expense,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.4,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$category · ${entry.date.month}/${entry.date.day} · ${entry.source}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.0,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${income ? '+' : '-'}${moneyText(entry.amount)}',
            style: TextStyle(
              color: color,
              fontSize: 15.2,
              height: 1,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

List<LedgerEntry> _premiumPeriodEntries(dynamic store, AnalyticsPeriod period) {
  final result = (store.entries as List<LedgerEntry>)
      .where(
        (entry) =>
            !entry.date.isBefore(period.start) &&
            !entry.date.isAfter(period.end) &&
            !entry.excludeFromAnalytics,
      )
      .toList(growable: false);
  final sorted = [...result]..sort((a, b) => b.date.compareTo(a.date));
  return sorted;
}
