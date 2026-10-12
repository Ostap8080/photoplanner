import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/stat_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNewShoot,
    required this.onAllShoots,
  });
  final VoidCallback onNewShoot;
  final VoidCallback onAllShoots;
  static const userName = 'Остапе';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 40,
        runSpacing: 20,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Привіт, $userName!',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ось що заплановано на сьогодні.',
                style: TextStyle(color: AppTheme.muted),
              ),
            ],
          ),
          AppButton(
            label: 'Нова зйомка',
            icon: Icons.add,
            onPressed: onNewShoot,
          ),
        ],
      ),
      const SizedBox(height: 36),
      const Wrap(
        spacing: 18,
        runSpacing: 18,
        children: [
          StatCard(
            label: 'Цього тижня',
            value: '4 зйомки',
            icon: Icons.calendar_today_outlined,
            color: Color(0xFF2455E8),
          ),
          StatCard(
            label: 'Завершені',
            value: '12',
            icon: Icons.check_circle_outline,
            color: Color(0xFF008748),
          ),
          StatCard(
            label: 'Нових клієнтів',
            value: '8',
            icon: Icons.people_outline,
            color: Color(0xFF8226DD),
          ),
        ],
      ),
      const SizedBox(height: 38),
      Text('Найближча подія', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 20),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E2E2)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Wrap(
          spacing: 24,
          runSpacing: 18,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F3F3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '21',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                  ),
                  Text('ВЕР'),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Рекламна зйомка бренду',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                const Text('14:00 - 16:30'),
                const SizedBox(height: 6),
                const Text(
                  'Студія «Квадрат», м. Львів',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
            const Chip(
              label: Text('Підтверджено'),
              backgroundColor: Color(0xFFDCFCE7),
              side: BorderSide.none,
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      TextButton(
        onPressed: onAllShoots,
        child: const Text('Переглянути всі фотосесії →'),
      ),
      const SizedBox(height: 20),
      const Text(
        'Демонстраційні дані',
        style: TextStyle(fontSize: 13, color: AppTheme.muted),
      ),
    ],
  );
}
