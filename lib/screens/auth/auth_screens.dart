import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth.dart';
import '../../core/request_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_field.dart';
import '../../core/widgets/auth_card.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagedAuthForm(mode: AuthMode.login);
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagedAuthForm(mode: AuthMode.register);
}

class ResetPasswordScreen extends StatelessWidget {
  const ResetPasswordScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagedAuthForm(mode: AuthMode.reset);
}

enum AuthMode { login, register, reset }

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, required this.mode});
  final AuthMode mode;
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class ManagedAuthForm extends StatelessWidget {
  const ManagedAuthForm({super.key, required this.mode});
  final AuthMode mode;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => RequestState(),
    child: AuthForm(mode: mode),
  );
}

class _AuthFormState extends State<AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _rememberMe = true;
  late final _terms = TapGestureRecognizer()
    ..onTap = () => _showNotice(
      'Умови використання',
      'PhotoPlanner — навчальний застосунок для планування фотосесій. '
          'Додавайте лише матеріали, які маєте право використовувати. '
          'Зберігайте пароль свого облікового запису в безпеці.',
    );
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _showNotice(
      'Конфіденційність',
      'Для входу використовується Firebase Authentication. '
          'Ім’я, електронна пошта та посилання на аватар належать вашому профілю. '
          'Опція «Запам’ятати мене» зберігає сеанс без збереження пароля.',
    );

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirmation]) {
      c.dispose();
    }
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  Future<void> _showNotice(String title, String text) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрити'),
        ),
      ],
    ),
  );

  Future<void> _submit() async {
    final request = context.read<RequestState>();
    if (request.busy || !_form.currentState!.validate()) return;
    final repository = AuthScope.of(context, listen: false);
    final mode = widget.mode;
    final ok = await request.run(
      () async {
        switch (mode) {
          case AuthMode.login:
            await repository.signInWithPersistence(
              email: _email.text,
              password: _password.text,
              rememberMe: _rememberMe,
            );
          case AuthMode.register:
            await repository.signUp(
              name: _name.text,
              email: _email.text,
              password: _password.text,
            );
          case AuthMode.reset:
            await repository.resetPassword(_email.text);
        }
      },
      feedback: mode == AuthMode.reset
          ? 'Якщо обліковий запис існує, інструкцію надіслано на вашу пошту. Перевірте також спам.'
          : null,
    );
    if (mounted && ok && mode == AuthMode.register) {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  Widget _loginOptions() => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: _rememberMe,
            semanticLabel: 'Запам’ятати мене',
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (value) => setState(() => _rememberMe = value ?? false),
          ),
          InkWell(
            onTap: () => setState(() => _rememberMe = !_rememberMe),
            child: const Text('Запам’ятати мене'),
          ),
        ],
      ),
      TextButton(
        onPressed: () => Navigator.pushNamed(context, '/reset-password'),
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        child: const Text('Забули пароль?'),
      ),
    ],
  );

  Widget _passwordFields({required bool register}) {
    final password = AppField(
      label: 'Пароль',
      hint: register ? 'Мінімум 8 символів' : null,
      password: true,
      controller: _password,
      validator: register ? Validators.password : Validators.requiredPassword,
    );
    if (!register) return password;

    final confirmation = AppField(
      label: 'Підтвердження',
      hint: 'Повторіть пароль',
      password: true,
      controller: _confirmation,
      validator: (value) => value == _password.text && (value ?? '').isNotEmpty
          ? null
          : 'Паролі не збігаються.',
    );
    return LayoutBuilder(
      builder: (_, constraints) => constraints.maxWidth >= 320
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: password),
                const SizedBox(width: 16),
                Expanded(child: confirmation),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [password, const SizedBox(height: 16), confirmation],
            ),
    );
  }

  Widget _consentField() => FormField<bool>(
    initialValue: false,
    validator: (value) =>
        value == true ? null : 'Підтвердіть згоду з правилами.',
    builder: (state) {
      const linkStyle = TextStyle(color: AppTheme.blue);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: state.value ?? false,
                semanticLabel: 'Погоджуюся з умовами використання',
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: state.didChange,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text.rich(
                    TextSpan(
                      text: 'Я погоджуюся з ',
                      children: [
                        TextSpan(
                          text: 'Умовами використання',
                          style: linkStyle,
                          recognizer: _terms,
                        ),
                        const TextSpan(text: ' та '),
                        TextSpan(
                          text: 'Політикою конфіденційності',
                          style: linkStyle,
                          recognizer: _privacy,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (state.hasError)
            Text(
              state.errorText!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final request = context.watch<RequestState>();
    final busy = request.busy;
    final message = request.message;
    final success = request.success;
    final register = widget.mode == AuthMode.register;
    final reset = widget.mode == AuthMode.reset;
    final title = register
        ? 'Створення акаунту'
        : reset
        ? 'Відновлення пароля'
        : 'Вхід у систему';
    return PopScope(
      canPop: !busy,
      child: AuthCard(
        title: title,
        subtitle: switch (widget.mode) {
          AuthMode.login => 'Організуйте свої зйомки ефективно',
          AuthMode.register => 'Приєднуйтесь до PhotoPlanner',
          AuthMode.reset => 'Вкажіть електронну пошту вашого акаунту',
        },
        icon: switch (widget.mode) {
          AuthMode.login => Icons.camera_alt_outlined,
          AuthMode.register => Icons.person_add_alt_1_outlined,
          AuthMode.reset => Icons.lock_reset,
        },
        wide: register,
        children: [
          Form(
            key: _form,
            child: AutofillGroup(
              child: AbsorbPointer(
                absorbing: busy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (register) ...[
                      AppField(
                        label: 'Ім’я та Прізвище',
                        hint: 'Напр. Остап Дубей',
                        controller: _name,
                        validator: Validators.name,
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppField(
                      label: register ? 'Електронна пошта' : 'Email',
                      hint: 'mail@example.com',
                      email: true,
                      controller: _email,
                      validator: Validators.email,
                    ),
                    if (!reset) ...[
                      const SizedBox(height: 16),
                      _passwordFields(register: register),
                    ],
                    if (register) ...[
                      const SizedBox(height: 14),
                      _consentField(),
                    ],
                    if (!register && !reset) ...[
                      const SizedBox(height: 4),
                      _loginOptions(),
                    ],
                    const SizedBox(height: 20),
                    if (message != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: TextStyle(
                            color: success
                                ? const Color(0xFF107C41)
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (busy) const Center(child: CircularProgressIndicator()),
                    if (busy) const SizedBox(height: 12),
                    AppButton(
                      label: busy
                          ? 'Зачекайте…'
                          : register
                          ? 'Зареєструватися'
                          : reset
                          ? 'Надіслати інструкцію'
                          : 'Увійти',
                      onPressed: busy ? null : _submit,
                    ),
                    const SizedBox(height: 12),
                    if (!register && !reset)
                      AppButton(
                        label: 'Створити новий акаунт',
                        secondary: true,
                        onPressed: busy
                            ? null
                            : () => Navigator.pushNamed(context, '/register'),
                      )
                    else
                      TextButton(
                        onPressed: busy ? null : () => Navigator.pop(context),
                        child: register
                            ? const Text.rich(
                                TextSpan(
                                  text: 'Уже маєте акаунт? ',
                                  style: TextStyle(color: AppTheme.muted),
                                  children: [
                                    TextSpan(
                                      text: 'Увійти',
                                      style: TextStyle(
                                        color: AppTheme.blue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const Text('Повернутися до входу'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
