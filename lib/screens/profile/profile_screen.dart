import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_config.dart';
import '../../core/auth.dart';
import '../../core/cloud_config.dart';
import '../../core/request_state.dart';
import '../../core/telemetry.dart';
import '../../core/widgets/app_field.dart';
import 'avatar_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profile = GlobalKey<FormState>();
  final _security = GlobalKey<FormState>();
  final _messageKey = GlobalKey();
  final _name = TextEditingController();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _draftPhoto = '';
  bool _loaded = false;
  bool _showUploadIssue = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = AuthScope.of(context).user;
    if (!_loaded && user != null) {
      _name.text = user.name;
      _draftPhoto = user.photoUrl ?? '';
      _loaded = true;
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _current, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _run(
    GlobalKey<FormState>? form,
    Future<void> Function() action,
    String success,
  ) async {
    final request = context.read<RequestState>();
    if (request.busy || (form != null && !form.currentState!.validate())) {
      return;
    }
    if (_showUploadIssue) setState(() => _showUploadIssue = false);
    await request.run(action, feedback: success);
    if (mounted) _scrollToMessage();
  }

  void _scrollToMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final messageContext = _messageKey.currentContext;
      if (mounted && messageContext != null) {
        Scrollable.ensureVisible(
          messageContext,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  Future<void> _choosePhoto(AppUser user, AvatarState? upload) async {
    final choice = await showDialog<({String url, bool upload})>(
      context: context,
      builder: (_) =>
          _PhotoDialog(initialUrl: _draftPhoto, canUpload: upload != null),
    );
    if (!mounted || choice == null) return;
    if (choice.upload && upload != null) {
      setState(() => _showUploadIssue = true);
      final url = await upload.selectAndUpload(user.uid);
      if (!mounted) return;
      if (url != null) {
        setState(() {
          _draftPhoto = url;
          _showUploadIssue = false;
        });
      } else if (upload.message != null) {
        _scrollToMessage();
      }
    } else {
      setState(() {
        _draftPhoto = choice.url;
        _showUploadIssue = false;
      });
    }
  }

  Future<void> _changeEmail(AuthRepository auth, String email) async {
    final input = await showDialog<({String email, String password})>(
      context: context,
      builder: (_) => _EmailDialog(initialEmail: email),
    );
    if (!mounted || input == null) return;
    await _run(
      null,
      () => auth.changeEmail(email: input.email, password: input.password),
      'На нову адресу надіслано лист підтвердження. Після переходу за посиланням увійдіть знову.',
    );
  }

  Widget _identity(AppUser user, VoidCallback? onPhoto) {
    final name = user.name.trim().isEmpty ? user.email : user.name.trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join()
        .toUpperCase();
    final colors = Theme.of(context).colorScheme;
    final photo = CloudConfig.isAvatarUrl(Uri.tryParse(_draftPhoto))
        ? NetworkImage(_draftPhoto)
        : null;
    return Column(
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: CircleAvatar(
              radius: 59,
              backgroundColor: colors.primary,
              foregroundImage: photo,
              onForegroundImageError: photo == null ? null : (_, _) {},
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F6FF),
            border: Border.all(color: const Color(0xFFD6E5FB)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            'Фотограф',
            style: TextStyle(
              color: colors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 192,
          child: OutlinedButton(
            onPressed: onPhoto,
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.onSurface,
              side: const BorderSide(color: Color(0xFFCCCCCC)),
              minimumSize: const Size(0, 36),
              textStyle: const TextStyle(
                fontFamily: 'Segoe UI',
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Оновити фото'),
          ),
        ),
        if (_draftPhoto != (user.photoUrl ?? ''))
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Збережіть зміни, щоб застосувати фото.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF616161), fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _personal(AuthRepository auth, AppUser user, bool busy) => Form(
    key: _profile,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ProfileHeading('Особисті дані'),
        _ProfilePair(
          first: AppField(
            key: const Key('profile-name'),
            label: 'Ім’я та Прізвище',
            controller: _name,
            validator: Validators.name,
          ),
          second: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Email (Логін)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey(user.email),
                initialValue: user.email,
                readOnly: true,
                decoration: InputDecoration(
                  suffixIcon: IconButton(
                    tooltip: 'Змінити email',
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    onPressed: busy
                        ? null
                        : () => _changeEmail(auth, user.email),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: busy
                ? null
                : () => _run(
                    _profile,
                    () => auth.updateProfile(
                      name: _name.text,
                      photoUrl: _draftPhoto,
                    ),
                    'Профіль збережено.',
                  ),
            child: const Text('Зберегти зміни'),
          ),
        ),
      ],
    ),
  );

  Widget _passwordForm(AuthRepository auth, bool busy) => Form(
    key: _security,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ProfileHeading('Безпека', icon: Icons.lock_outline),
        AppField(
          key: const Key('profile-current-password'),
          label: 'Поточний пароль',
          hint: 'Введіть поточний пароль',
          controller: _current,
          password: true,
          validator: Validators.requiredPassword,
        ),
        const SizedBox(height: 16),
        _ProfilePair(
          first: AppField(
            key: const Key('profile-new-password'),
            label: 'Новий пароль',
            hint: 'Мінімум 8 символів',
            controller: _password,
            password: true,
            validator: Validators.password,
          ),
          second: AppField(
            key: const Key('profile-password-confirmation'),
            label: 'Підтвердження',
            hint: 'Повторіть пароль',
            controller: _confirm,
            password: true,
            validator: (value) =>
                value == _password.text && (value ?? '').isNotEmpty
                ? null
                : 'Паролі не збігаються.',
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: const BorderSide(color: Color(0xFFFFBCB9)),
            ),
            onPressed: busy
                ? null
                : () => _run(_security, () async {
                    await auth.changePassword(
                      currentPassword: _current.text,
                      newPassword: _password.text,
                    );
                    if (!mounted) return;
                    _current.clear();
                    _password.clear();
                    _confirm.clear();
                    _security.currentState?.reset();
                  }, 'Пароль успішно оновлено.'),
            child: const Text('Оновити пароль'),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final request = context.watch<RequestState>();
    final upload = context.watch<AvatarState?>();
    final busy = request.busy || (upload?.busy ?? false);
    final uploadError = _showUploadIssue ? upload?.message : null;
    final message = uploadError ?? request.message;
    final success = uploadError == null && request.success;
    final auth = AuthScope.of(context);
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final identity = _identity(
      user,
      busy ? null : () => _choosePhoto(user, upload),
    );
    final settings = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _personal(auth, user, busy),
        const SizedBox(height: 30),
        _passwordForm(auth, busy),
      ],
    );
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          isDense: true,
          constraints: const BoxConstraints(minHeight: 40),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Segoe UI',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      child: AbsorbPointer(
        absorbing: busy,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Налаштування профілю',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 28),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (message != null)
                  Padding(
                    key: _messageKey,
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(
                          color: success
                              ? Colors.green.shade800
                              : theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 590) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          identity,
                          const SizedBox(height: 24),
                          settings,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 192, child: identity),
                        const SizedBox(width: 40),
                        Expanded(child: settings),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 36),
                _EnvironmentCard(
                  config: context.watch<AppConfig?>() ?? AppConfig.prod(),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 16),
                  leading: const Icon(Icons.bug_report_outlined, size: 18),
                  title: const Text('Перевірка моніторингу'),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => _run(
                                null,
                                Telemetry.testError,
                                'Тестову помилку зареєстровано у сервісі моніторингу.',
                              ),
                        child: const Text('Надіслати тестову помилку'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeading extends StatelessWidget {
  const _ProfileHeading(this.title, {this.icon});

  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const Divider(height: 26, color: Color(0xFFE0E0E0)),
      const SizedBox(height: 4),
    ],
  );
}

class _ProfilePair extends StatelessWidget {
  const _ProfilePair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth >= 350
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 16),
              Expanded(child: second),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 16), second],
          ),
  );
}

class _PhotoDialog extends StatefulWidget {
  const _PhotoDialog({required this.initialUrl, required this.canUpload});

  final String initialUrl;
  final bool canUpload;

  @override
  State<_PhotoDialog> createState() => _PhotoDialogState();
}

class _PhotoDialogState extends State<_PhotoDialog> {
  final _form = GlobalKey<FormState>();
  late final _url = TextEditingController(text: widget.initialUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Оновити фото'),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.canUpload) ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pop(context, (url: '', upload: true)),
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Вибрати й завантажити фото'),
                ),
                const SizedBox(height: 20),
              ],
              AppField(
                key: const Key('profile-photo-url'),
                label: 'Посилання на фото',
                hint: 'https://…',
                controller: _url,
                validator: Validators.photo,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Скасувати'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (url: _url.text.trim(), upload: false));
          }
        },
        child: const Text('Застосувати'),
      ),
    ],
  );
}

class _EmailDialog extends StatefulWidget {
  const _EmailDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_EmailDialog> createState() => _EmailDialogState();
}

class _EmailDialogState extends State<_EmailDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Зміна електронної пошти'),
    content: SizedBox(
      width: 380,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppField(
                label: 'Новий email',
                controller: _email,
                email: true,
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              AppField(
                label: 'Пароль для підтвердження email',
                controller: _password,
                password: true,
                validator: Validators.requiredPassword,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Скасувати'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (
              email: _email.text.trim(),
              password: _password.text,
            ));
          }
        },
        child: const Text('Підтвердити нову пошту'),
      ),
    ],
  );
}

class _EnvironmentCard extends StatelessWidget {
  const _EnvironmentCard({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final isDev = config.isDev;
    return Container(
      key: const Key('profile-environment-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDev ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
        border: Border.all(
          color: isDev ? const Color(0xFFFDE68A) : const Color(0xFFE2E8F0),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDev ? Icons.developer_mode : Icons.verified_outlined,
                size: 18,
                color: isDev
                    ? const Color(0xFFB45309)
                    : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Конфігурація середовища',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDev
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  config.environment.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDev
                        ? const Color(0xFF92400E)
                        : const Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 20,
            runSpacing: 6,
            children: [
              Text('Назва: ${config.appName}'),
              Text(
                'Логування: ${config.enableLogging ? 'Увімкнено' : 'Вимкнено'}',
              ),
              Text(
                'Телеметрія: ${config.enableTelemetry ? 'Увімкнено' : 'Вимкнено'}',
              ),
              Text('Firestore: ${config.firestoreHost}'),
            ],
          ),
        ],
      ),
    );
  }
}
