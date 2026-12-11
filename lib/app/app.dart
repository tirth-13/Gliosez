
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/repositories/project_repository.dart';
import '../features/auth/screens/auth_screen.dart';
import '../features/dashboard/providers/project_controller.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

class GliosezApp extends StatelessWidget {
  const GliosezApp({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return MaterialApp(
      title: 'Gliosez',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder<AuthState>(
        stream: supabase.auth.onAuthStateChange,
        builder: (context, snapshot) {
          final session =
              snapshot.data?.session ?? supabase.auth.currentSession;

          if (session == null) {
            return const AuthScreen();
          }

          return ChangeNotifierProvider(
            create: (_) => ProjectController(ProjectRepository()),
            child: const DashboardScreen(),
          );
        },
      ),
    );
  }
}
