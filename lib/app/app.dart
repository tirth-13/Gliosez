import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/repositories/project_repository.dart';
import '../features/dashboard/providers/project_controller.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

class GliosezApp extends StatelessWidget {
  const GliosezApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProjectController(ProjectRepository()),
      child: MaterialApp(
        title: 'Gliosez',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const DashboardScreen(),
      ),
    );
  }
}
