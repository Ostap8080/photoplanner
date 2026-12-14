import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/stat_card.dart';
import '../planner/planner_screen.dart';
import '../planner/planner_state.dart';
import '../planner/shoot_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNewShoot,
    required this.onAllShoots,
  });
  final VoidCallback onNewShoot;
  final VoidCallback onAllShoots;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name =
        AuthScope.of(context).user?.name.trim().split(RegExp(r'\s+')).first ??
        '';
    final planner = context.watch<PlannerState>();
    final shoots = planner.entries(PlannerKind.shoot).toList();
    final today = DateUtils.dateOnly(DateTime.now());
    final week = DateUtils.addDaysToDate(today, 1 - today.weekday);
    final nextWeek = DateUtils.addDaysToDate(week, 7);
    final thisWeek = shoots.where((entry) {
      final date = DateTime.tryParse(entry.fields[1]);
      return date != null && !date.isBefore(week) && date.isBefore(nextWeek);
    }).length;
    final upcoming =
        shoots.where((entry) {
          final starts = DateTime.tryParse(
            '${entry.fields[1]}T${entry.fields[2]}',
          );
          return starts != null &&
              !starts.isBefore(today) &&
              entry.fields[4] != 'Завершено';
        }).toList()..sort(
          (a, b) => '${a.fields[1]} ${a.fields[2]}'.compareTo(
            '${b.fields[1]} ${b.fields[2]}',
          ),
        );
    final next = upcoming.firstOrNull;
    final stats = [
      StatCard(
        label: 'Цього тижня',
        value: '$thisWeek',
        icon: Icons.event_outlined,
        color: const Color(0xFF0F55D6),
      ),
      StatCard(
        label: 'Завершені',
        value:
            '${shoots.where((entry) => entry.fields[4] == 'Завершено').length}',
        icon: Icons.check_circle_outline,
        color: const Color(0xFF087D39),
      ),
      StatCard(
        label: 'Клієнти',
        value:
            '${planner.entries(PlannerKind.contact).where((entry) => entry.fields[0] == 'Клієнт').length}',
        icon: Icons.groups_outlined,
        color: const Color(0xFF8419D5),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final greeting = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Привіт, ${name.isEmpty ? 'фотографе' : name}!',
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 5),
                const Text(
                  'Ось що заплановано на сьогодні.',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ],
            );
            final button = AppButton(
              label: 'Нова зйомка',
              icon: Icons.add,
              onPressed: onNewShoot,
            );
            if (constraints.maxWidth < 480) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [greeting, const SizedBox(height: 14), button],
              );
            }
            return Row(
              children: [
                Expanded(child: greeting),
                const SizedBox(width: 16),
                button,
              ],
            );
          },
        ),
        const SizedBox(height: 32),
        if (planner.loading)
          const LinearProgressIndicator()
        else ...[
          if (!planner.success && planner.message != null && shoots.isEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: planner.load,
                child: Text('${planner.message!} Повторити'),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 560) {
                return Column(
                  children: [
                    for (final (index, item) in stats.indexed) ...[
                      if (index > 0) const SizedBox(height: 10),
                      item,
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  for (final (index, item) in stats.indexed) ...[
                    if (index > 0) const SizedBox(width: 24),
                    Expanded(child: item),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 34),
          Text('Найближча подія', style: theme.textTheme.titleMedium),
          const SizedBox(height: 18),
          if (next != null)
            ShootCard(
              entry: next,
              onOpen: () => openPlannerDetails(context, planner, next),
              featured: true,
            )
          else
            const Text(
              'Майбутніх фотосесій немає.',
              style: TextStyle(color: AppTheme.muted),
            ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onAllShoots,
              child: const Text('Переглянути всі фотосесії →'),
            ),
          ),
        ],
      ],
    );
  }
}
