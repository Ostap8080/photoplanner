import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_config.dart';
import '../theme/app_theme.dart';

class AuthCard extends StatelessWidget {
  const AuthCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.icon = Icons.camera_alt_outlined,
    this.wide = false,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfig?>();
    final theme = Theme.of(context);
    final cardTheme = theme.copyWith(
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        hintStyle: const TextStyle(color: Color(0xFF737C8D)),
      ),
      textTheme: theme.textTheme.copyWith(
        bodyMedium: theme.textTheme.bodyMedium?.copyWith(fontSize: 14),
        bodyLarge: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF202020),
          backgroundColor: const Color(0xFFF5F5F5),
          minimumSize: const Size(0, 44),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: const TextStyle(
            fontFamily: 'Segoe UI',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final padding = constraints.maxWidth < 440 ? 16.0 : 24.0;
          return SingleChildScrollView(
            padding: EdgeInsets.all(padding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - padding * 2)
                    .clamp(0.0, double.infinity)
                    .toDouble(),
              ),
              child: Center(
                child: Container(
                  width: wide ? 460 : 420,
                  padding: EdgeInsets.all(
                    constraints.maxWidth < 440 ? 24 : (wide ? 32 : 40),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE2E2E2)),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 36,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Theme(
                    data: cardTheme,
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: CircleAvatar(
                              radius: wide ? 28 : 32,
                              backgroundColor: const Color(0xFFE5EFF9),
                              child: Icon(icon, size: 32, color: AppTheme.blue),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppTheme.muted),
                          ),
                          if (config?.showEnvBanner == true) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: Container(
                                key: const Key('env-badge-auth'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B),
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${config!.environment.label} · ${config.appName}',
                                  style: const TextStyle(
                                    color: Color(0xFF92400E),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
