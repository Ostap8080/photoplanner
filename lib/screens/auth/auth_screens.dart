import 'package:flutter/material.dart';

import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_field.dart';
import '../../core/widgets/auth_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _remember = true;
  @override
  Widget build(BuildContext context) => AuthCard(
    title: 'Вхід у систему',
    subtitle: 'Організуйте свої зйомки ефективно',
    children: [
      const AppField(label: 'Email', hint: 'ostap.photo@mail.com', email: true),
      const SizedBox(height: 20),
      const AppField(label: 'Пароль', hint: 'Введіть пароль', password: true),
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _remember,
                onChanged: (value) =>
                    setState(() => _remember = value ?? false),
              ),
              const Flexible(child: Text("Запам'ятати мене")),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/reset-password'),
            child: const Text('Забули пароль?'),
          ),
        ],
      ),
      const SizedBox(height: 18),
      AppButton(
        label: 'Увійти',
        onPressed: () => Navigator.pushReplacementNamed(context, '/home'),
      ),
      const SizedBox(height: 12),
      AppButton(
        label: 'Створити новий акаунт',
        secondary: true,
        onPressed: () => Navigator.pushNamed(context, '/register'),
      ),
    ],
  );
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});
  @override
  Widget build(BuildContext context) => AuthCard(
    title: 'Створення акаунту',
    subtitle: 'Почніть планувати свої фотосесії',
    children: [
      const AppField(label: "Ім'я та Прізвище", hint: 'Остап Дубей'),
      const SizedBox(height: 16),
      const AppField(label: 'Email', hint: 'ostap.photo@mail.com', email: true),
      const SizedBox(height: 16),
      const AppField(
        label: 'Пароль',
        hint: 'Мінімум 8 символів',
        password: true,
      ),
      const SizedBox(height: 16),
      const AppField(
        label: 'Підтвердження пароля',
        hint: 'Повторіть пароль',
        password: true,
      ),
      const SizedBox(height: 24),
      AppButton(
        label: 'Зареєструватися',
        onPressed: () {
          Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
        },
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Уже маєте акаунт? Увійти'),
      ),
    ],
  );
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  bool _submitted = false;
  @override
  Widget build(BuildContext context) => AuthCard(
    title: 'Відновлення пароля',
    subtitle: 'Вкажіть електронну пошту вашого акаунту',
    children: [
      const AppField(label: 'Email', hint: 'ostap.photo@mail.com', email: true),
      const SizedBox(height: 24),
      if (_submitted) ...[
        const Text(
          'Демонстрація запиту на відновлення. У цьому прототипі лист не надсилається.',
          style: TextStyle(color: Color(0xFF107C41)),
        ),
        const SizedBox(height: 16),
      ],
      AppButton(
        label: 'Надіслати інструкцію',
        onPressed: () => setState(() => _submitted = true),
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Повернутися до входу'),
      ),
    ],
  );
}
