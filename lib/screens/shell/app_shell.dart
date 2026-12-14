import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_config.dart';
import '../../core/auth.dart';
import '../../core/cloud_config.dart';
import '../../core/request_state.dart';
import '../../core/telemetry.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../planner/planner_screen.dart';
import '../planner/planner_state.dart';
import '../profile/avatar_repository.dart';
import '../profile/avatar_state.dart';
import '../profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _labels = [
    'Головна',
    'Всі фотосесії',
    'Клієнти та команда',
    'Профіль',
  ];
  static const _icons = [
    Icons.home_outlined,
    Icons.photo_library_outlined,
    Icons.people_outline,
    Icons.settings_outlined,
  ];
  int _selected = 0;
  bool _signingOut = false;

  void _select(int index, {bool closeDrawer = false}) {
    setState(() => _selected = index);
    Telemetry.event('screen_${['home', 'shoots', 'team', 'profile'][index]}');
    if (closeDrawer) Navigator.pop(context);
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await AuthScope.of(context, listen: false).signOut();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authError(error))));
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Widget _navigation(
    AppUser? user,
    ImageProvider? avatar,
    AppConfig config, {
    required bool drawer,
  }) {
    final name = user?.name.trim() ?? '';
    final words = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);
    final initials = words
        .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
        .join();
    return Material(
      color: AppTheme.sidebar,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: AppTheme.line)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 24, 20, 25),
              child: Row(
                children: [
                  const Icon(
                    Icons.camera_outlined,
                    color: AppTheme.blue,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      config.showEnvBanner ? 'PhotoPlanner' : config.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (config.showEnvBanner) ...[
                    const SizedBox(width: 6),
                    Container(
                      key: const Key('env-badge-sidebar'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        border: Border.all(color: const Color(0xFFF59E0B)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        config.environment.label,
                        style: const TextStyle(
                          color: Color(0xFF92400E),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            for (final index in [0, 1, 2]) _item(index, drawer: drawer),
            const Spacer(),
            _item(3, drawer: drawer),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 13),
              child: Divider(height: 16, color: AppTheme.line),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 9, right: 8, bottom: 12),
              child: ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                horizontalTitleGap: 12,
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.blue,
                  foregroundColor: Colors.white,
                  foregroundImage: avatar,
                  onForegroundImageError: avatar == null ? null : (_, _) {},
                  child: Text(
                    initials.isEmpty ? 'Ф' : initials,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                title: Text(
                  name.isEmpty ? user?.email ?? '' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Фотограф',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  tooltip: 'Вийти',
                  onPressed: _signingOut ? null : _signOut,
                  icon: const Icon(Icons.logout, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(int index, {required bool drawer}) {
    final selected = index == _selected;
    final shape = BorderRadius.circular(6);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? const Color(0xFFE7E7E7) : Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: () => _select(index, closeDrawer: drawer),
          child: SizedBox(
            height: 36,
            child: Row(
              children: [
                SizedBox(
                  width: 3,
                  height: 18,
                  child: selected
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppTheme.blue,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 11),
                Icon(_icons[index], size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _labels[index],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 810;
    final config = context.watch<AppConfig?>() ?? AppConfig.prod();
    final user = AuthScope.of(context).user;
    final photoUrl = user?.photoUrl?.trim() ?? '';
    final avatar = CloudConfig.isAvatarUrl(Uri.tryParse(photoUrl))
        ? NetworkImage(photoUrl)
        : null;
    final page = switch (_selected) {
      0 => SingleChildScrollView(
        padding: EdgeInsets.all(wide ? 32 : 20),
        child: HomeScreen(
          onNewShoot: () => openPlannerEditor(context, PlannerKind.shoot),
          onAllShoots: () => _select(1),
        ),
      ),
      1 => const PlannerScreen(key: ValueKey(1), kind: PlannerKind.shoot),
      2 => const PlannerScreen(key: ValueKey(2), kind: PlannerKind.contact),
      _ => ChangeNotifierProvider(
        create: (_) => RequestState(),
        child: ChangeNotifierProvider(
          create: (context) => AvatarState(
            AvatarRepository(context.read<AuthRepository>(), config: config),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(wide ? 36 : 20),
            child: const ProfileScreen(),
          ),
        ),
      ),
    };
    return Scaffold(
      appBar: wide ? null : AppBar(title: Text(_labels[_selected])),
      drawer: wide
          ? null
          : Drawer(child: _navigation(user, avatar, config, drawer: true)),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            SizedBox(
              width: 256,
              child: _navigation(user, avatar, config, drawer: false),
            ),
          Expanded(child: page),
        ],
      ),
    );
  }
}
