import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'planner_entry.dart';

class ShootCard extends StatelessWidget {
  const ShootCard({
    super.key,
    required this.entry,
    required this.onOpen,
    this.onEdit,
    this.onDelete,
    this.featured = false,
    this.showActions = false,
  });

  final PlannerEntry entry;
  final VoidCallback onOpen;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool featured;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final fields = entry.fields;
    final date = DateTime.tryParse(fields[1]);
    final confirmed = fields[4] == 'Підтверджено';
    final count = fields[5]
        .split(',')
        .where((item) => item.trim().isNotEmpty)
        .length;
    final (status, foreground, fill, border) = switch (fields[4]) {
      'Підтверджено' => (
        'Підтверджена',
        const Color(0xFF08622D),
        const Color(0xFFDCFBE8),
        const Color(0xFFACF1C9),
      ),
      'Завершено' => (
        'Завершена',
        const Color(0xFF4A5460),
        const Color(0xFFF0F1F3),
        const Color(0xFFDEE2E7),
      ),
      'Заплановано' => (
        'Запланована',
        const Color(0xFF174AB4),
        const Color(0xFFDCEBFF),
        const Color(0xFFC7DEFF),
      ),
      _ => (
        fields[4],
        AppTheme.muted,
        const Color(0xFFF3F3F3),
        const Color(0xFFE3E3E3),
      ),
    };
    final badge = Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
    final title = Text(
      entry.title,
      style: TextStyle(
        fontSize: featured ? 20 : 16,
        fontWeight: FontWeight.w600,
      ),
    );
    final cardBody = InkWell(
      key: ValueKey('shoot-open-${entry.id}'),
      onTap: onOpen,
      child: Padding(
        padding: EdgeInsets.all(featured ? 24 : 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _ShootDate(date: date, featured: featured, emphasized: confirmed),
            SizedBox(width: featured ? 24 : 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    runSpacing: 5,
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [title, badge],
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 15,
                    runSpacing: 5,
                    children: [
                      if (fields[2].isNotEmpty)
                        _ShootMeta(Icons.schedule, fields[2]),
                      if (fields[3].isNotEmpty)
                        _ShootMeta(Icons.location_on_outlined, fields[3]),
                      if (!featured && count > 0)
                        _ShootMeta(Icons.groups_outlined, 'Учасники: $count'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppTheme.line),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final actions = !showActions
                ? null
                : _ShootActions(
                    entry: entry,
                    onEdit: onEdit,
                    onDelete: onDelete,
                  );
            if (featured) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(
                      width: 4,
                      child: ColoredBox(color: AppTheme.blue),
                    ),
                    Expanded(child: cardBody),
                  ],
                ),
              );
            }
            if (actions == null) return cardBody;
            if (constraints.maxWidth < 465) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cardBody,
                  Align(alignment: Alignment.centerRight, child: actions),
                  const SizedBox(height: 12),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: cardBody),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShootActions extends StatelessWidget {
  const _ShootActions({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });
  final PlannerEntry entry;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button('Редагувати', Icons.edit_outlined, onEdit, action: 'edit'),
        const SizedBox(width: 8),
        _button(
          'Видалити',
          Icons.delete_outline,
          onDelete,
          action: 'delete',
          color: const Color(0xFFC61923),
        ),
      ],
    ),
  );

  Widget _button(
    String label,
    IconData icon,
    VoidCallback? onPressed, {
    required String action,
    Color color = const Color(0xFF242424),
  }) => IconButton.outlined(
    key: ValueKey('shoot-$action-${entry.id}'),
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: 18),
    style: IconButton.styleFrom(
      foregroundColor: color,
      side: const BorderSide(color: Color(0xFFD1D1D1)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      fixedSize: const Size(36, 40),
      minimumSize: const Size(36, 40),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

class _ShootDate extends StatelessWidget {
  const _ShootDate({
    required this.date,
    required this.featured,
    required this.emphasized,
  });
  final DateTime? date;
  final bool featured;
  final bool emphasized;
  static const _months = [
    'СІЧ',
    'ЛЮТ',
    'БЕР',
    'КВІ',
    'ТРА',
    'ЧЕР',
    'ЛИП',
    'СЕР',
    'ВЕР',
    'ЖОВ',
    'ЛИС',
    'ГРУ',
  ];

  @override
  Widget build(BuildContext context) {
    final value = date;
    final tinted = emphasized && !featured;
    final ink = tinted ? AppTheme.blue : AppTheme.muted;
    return Container(
      width: featured ? 96 : 64,
      height: featured ? 84 : 64,
      decoration: BoxDecoration(
        color: tinted ? const Color(0xFFECF5FF) : const Color(0xFFF4F4F4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tinted ? const Color(0xFFD2E7FF) : AppTheme.line,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value == null ? '—' : value.day.toString().padLeft(2, '0'),
            style: TextStyle(
              fontSize: featured ? 25 : 18,
              fontWeight: FontWeight.w700,
              color: featured ? const Color(0xFF202020) : ink,
            ),
          ),
          if (value != null)
            Text(
              _months[value.month - 1],
              style: TextStyle(fontSize: 11, color: ink),
            ),
        ],
      ),
    );
  }
}

class _ShootMeta extends StatelessWidget {
  const _ShootMeta(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppTheme.muted),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
      ),
    ],
  );
}
