import 'package:material_ui/material_ui.dart';

import '../features/dashboard/screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

class GliosezApp extends StatelessWidget {
  const GliosezApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gliosez',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const DashboardScreen(),
    );
  }
}
