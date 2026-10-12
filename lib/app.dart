import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/auth/auth_screens.dart';
import 'screens/shell/app_shell.dart';

class PhotoPlannerApp extends StatelessWidget {
  const PhotoPlannerApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PhotoPlanner',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    initialRoute: '/login',
    routes: {
      '/login': (_) => const LoginScreen(),
      '/register': (_) => const RegisterScreen(),
      '/reset-password': (_) => const ResetPasswordScreen(),
      '/home': (_) => const AppShell(),
    },
  );
}
