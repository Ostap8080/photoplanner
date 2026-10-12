import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/demo_notice.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selected = 0;
  void _select(int index) {
    setState(() => _selected = index);
    if (MediaQuery.sizeOf(context).width < 850) Navigator.pop(context);
  }

  Widget _navigation() => Material(
    color: const Color(0xFFF3F3F3),
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32, horizontal: 20),
          child: Row(
            children: [
              Icon(Icons.camera_outlined, color: AppTheme.blue, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'PhotoPlanner',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        _item('Головна', Icons.home_outlined, 0),
        _item('Всі фотосесії', Icons.photo_library_outlined, 1),
        _item('Клієнти та команда', Icons.people_outline, 2),
        const Spacer(),
        _item('Профіль', Icons.settings_outlined, 3),
        const ListTile(
          leading: CircleAvatar(
            backgroundColor: AppTheme.blue,
            foregroundColor: Colors.white,
            child: Text('ОД'),
          ),
          title: Text('Остап Д.'),
          subtitle: Text('Фотограф'),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextButton.icon(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
              (_) => false,
            ),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Вийти'),
          ),
        ),
      ],
    ),
  );
  Widget _item(String label, IconData icon, int index) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      selected: _selected == index,
      selectedTileColor: const Color(0xFFE5E5E5),
      selectedColor: AppTheme.blue,
      leading: Icon(icon),
      title: Text(label),
      onTap: () => _select(index),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      appBar: wide ? null : AppBar(title: const Text('PhotoPlanner')),
      drawer: wide ? null : Drawer(child: _navigation()),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (wide) SizedBox(width: 260, child: _navigation()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 36 : 20),
              child: switch (_selected) {
                0 => HomeScreen(
                  onNewShoot: () => showDemoNotice(
                    context,
                    'Форма нової зйомки буде реалізована на наступному етапі.',
                  ),
                  onAllShoots: () => setState(() => _selected = 1),
                ),
                3 => const ProfileScreen(),
                _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selected == 1 ? 'Всі фотосесії' : 'Клієнти та команда',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Розділ підготовлено для наступних лабораторних робіт.',
                    ),
                  ],
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
