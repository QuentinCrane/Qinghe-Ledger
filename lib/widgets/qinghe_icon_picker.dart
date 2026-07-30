import 'package:flutter/material.dart';

import '../core/qinghe_icons.dart';
import '../core/qinghe_motion.dart';

class QingheIconPicker extends StatefulWidget {
  const QingheIconPicker({
    super.key,
    required this.selectedKey,
    required this.onSelected,
    this.fillAvailableHeight = false,
  });

  final String selectedKey;
  final ValueChanged<String> onSelected;
  final bool fillAvailableHeight;

  @override
  State<QingheIconPicker> createState() => _QingheIconPickerState();
}

class _QingheIconPickerState extends State<QingheIconPicker> {
  final _search = TextEditingController();
  String query = '';
  String group = '全部';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalized = query.trim().toLowerCase();
    final groups = <String>{
      '全部',
      ...QingheIconCatalog.categoryChoices.map((choice) => choice.group),
    }.toList();
    final choices = QingheIconCatalog.categoryChoices.where((choice) {
      final matchesGroup = group == '全部' || choice.group == group;
      if (!matchesGroup) return false;
      if (normalized.isEmpty) return true;
      return choice.label.toLowerCase().contains(normalized) ||
          choice.group.toLowerCase().contains(normalized) ||
          choice.key.toLowerCase().contains(normalized);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _search,
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            labelText: '搜索图标',
            hintText: '餐饮、出行、储蓄……',
            prefixIcon: const Icon(QingheIcons.search),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: '清空',
                    onPressed: () {
                      _search.clear();
                      setState(() => query = '');
                    },
                    icon: const Icon(QingheIcons.closeIcon),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: groups.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(item),
                  selected: group == item,
                  onSelected: (_) => setState(() => group = item),
                ),
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '内置 ${QingheIconCatalog.categoryChoices.length} 个 Phosphor 分类图标 · 当前 ${choices.length} 个',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (widget.fillAvailableHeight)
          Expanded(child: _buildGrid(context, choices))
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: _buildGrid(context, choices),
          ),
      ],
    );
  }

  Widget _buildGrid(BuildContext context, List<QingheIconChoice> choices) {
    if (choices.isEmpty) {
      return const SizedBox(
        height: 80,
        child: Center(child: Text('没有匹配的图标')),
      );
    }
    return GridView.builder(
      itemCount: choices.length,
      shrinkWrap: !widget.fillAvailableHeight,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: .92,
      ),
      itemBuilder: (context, index) {
        final choice = choices[index];
        final selected = choice.key == widget.selectedKey;
        return Semantics(
          button: true,
          selected: selected,
          label: '${choice.label}图标',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => widget.onSelected(choice.key),
            child: AnimatedContainer(
              duration: QingheMotion.resolve(context, QingheMotion.small),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: selected
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: .55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(choice.icon, size: 24),
                  const SizedBox(height: 5),
                  Text(
                    choice.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<String?> showQingheIconPickerSheet({
  required BuildContext context,
  required String selectedKey,
  String title = '选择图标',
}) {
  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: .9,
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: QingheIconPicker(
                  selectedKey: selectedKey,
                  fillAvailableHeight: true,
                  onSelected: (value) => Navigator.pop(sheetContext, value),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
