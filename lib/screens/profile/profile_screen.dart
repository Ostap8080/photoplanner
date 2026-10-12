import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_field.dart';
import '../../core/widgets/demo_notice.dart';
import '../../core/widgets/field_pair.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  Widget _avatar(BuildContext context) => SizedBox(
    width: 220,
    child: Column(
      children: [
        const CircleAvatar(
          radius: 65,
          backgroundColor: AppTheme.blue,
          foregroundColor: Colors.white,
          child: Text('ОД', style: TextStyle(fontSize: 46)),
        ),
        const SizedBox(height: 20),
        const Text(
          'Остап Дубей',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        const Chip(
          label: Text('Група ПЗ-23'),
          backgroundColor: Color(0xFFEAF3FF),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Оновити фото',
          secondary: true,
          onPressed: () =>
              showDemoNotice(context, 'Заміна аватара підготовлена.'),
        ),
      ],
    ),
  );
  Widget _form(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Особисті дані', style: Theme.of(context).textTheme.titleLarge),
      const Divider(height: 26),
      const FieldPair(
        first: AppField(label: "Ім'я та Прізвище", initialValue: 'Остап Дубей'),
        second: AppField(
          label: 'Email (Логін)',
          initialValue: 'ostap.photo@mail.com',
          email: true,
        ),
      ),
      const SizedBox(height: 18),
      Align(
        alignment: Alignment.centerRight,
        child: AppButton(
          label: 'Зберегти зміни',
          onPressed: () =>
              showDemoNotice(context, 'Редагування профілю продемонстровано.'),
        ),
      ),
      const SizedBox(height: 30),
      Text('Безпека', style: Theme.of(context).textTheme.titleLarge),
      const Divider(height: 26),
      const AppField(
        label: 'Поточний пароль',
        hint: 'Введіть поточний пароль',
        password: true,
      ),
      const SizedBox(height: 16),
      const FieldPair(
        first: AppField(
          label: 'Новий пароль',
          hint: 'Мінімум 8 символів',
          password: true,
        ),
        second: AppField(
          label: 'Підтвердження',
          hint: 'Повторіть пароль',
          password: true,
        ),
      ),
      const SizedBox(height: 18),
      Align(
        alignment: Alignment.centerRight,
        child: AppButton(
          label: 'Оновити пароль',
          secondary: true,
          onPressed: () =>
              showDemoNotice(context, 'Зміну пароля продемонстровано.'),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Налаштування профілю',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 30),
      LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 720
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _avatar(context),
                  const SizedBox(width: 40),
                  Expanded(child: _form(context)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: _avatar(context)),
                  const SizedBox(height: 30),
                  _form(context),
                ],
              ),
      ),
    ],
  );
}
