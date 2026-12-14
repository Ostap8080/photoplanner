import 'package:provider/provider.dart';
import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/auth.dart';
import 'core/telemetry.dart';
import 'screens/auth/auth_screens.dart';
import 'screens/shell/app_shell.dart';
import 'screens/planner/planner_state.dart';
import 'screens/planner/planner_repository.dart';

class PhotoPlannerApp extends StatelessWidget {
  const PhotoPlannerApp({
    super.key,
    required this.repository,
    this.plannerFactory,
    this.config,
  });
  final PlannerRepository Function(AuthRepository, String)? plannerFactory;
  final AuthRepository repository;
  final AppConfig? config;

  @override
  Widget build(BuildContext context) {
    final activeConfig = config ?? AppConfig.prod();
    return Provider<AppConfig>.value(
      value: activeConfig,
      child: AuthScope(
        repository: repository,
        child: MaterialApp(
          title: activeConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          navigatorObservers: [AnalyticsObserver()],
          builder: (context, child) {
            if (child == null || !activeConfig.showEnvBanner) {
              return child ?? const SizedBox.shrink();
            }
            return Banner(
              message: activeConfig.environment.label,
              location: BannerLocation.topEnd,
              color: const Color(0xFFD97706),
              textStyle: const TextStyle(
                fontFamily: 'Segoe UI',
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
              child: child,
            );
          },
          home: AuthGate(plannerFactory: plannerFactory),
          routes: {
            '/login': (_) => AuthGate(plannerFactory: plannerFactory),
            '/register': (_) => const RegisterScreen(),
            '/reset-password': (_) => const ResetPasswordScreen(),
            '/home': (_) => AuthGate(plannerFactory: plannerFactory),
          },
        ),
      ),
    );
  }
}

// ✨✨✨
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.plannerFactory});
  final PlannerRepository Function(AuthRepository, String)? plannerFactory;
  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    if (auth.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.user;
    return user == null
        ? const LoginScreen()
        : ChangeNotifierProvider(
            key: ValueKey(user.uid),
            create: (_) => PlannerState(
              plannerFactory?.call(auth, user.uid) ?? MemoryPlannerRepository(),
            )..load(),
            child: const AppShell(),
          );
  }
}
