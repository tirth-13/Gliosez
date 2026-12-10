import 'package:material_ui/material_ui.dart';

import '../widgets/dashboard_stat_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gliosez',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profile',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Development overview',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Your workspace for building, learning and tracking progress.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 28),

              Text(
                'Project overview',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: const [
                  DashboardStatCard(
                    title: 'Current focus',
                    value: 'Architecture',
                    icon: Icons.account_tree_outlined,
                    accentColor: Color(0xFF536DFE),
                  ),
                  DashboardStatCard(
                    title: 'Target platform',
                    value: 'Android',
                    icon: Icons.phone_android,
                    accentColor: Color(0xFF16A085),
                  ),
                  DashboardStatCard(
                    title: 'Language',
                    value: 'Dart',
                    icon: Icons.code,
                    accentColor: Color(0xFFE67E22),
                  ),
                  DashboardStatCard(
                    title: 'Framework',
                    value: 'Flutter',
                    icon: Icons.widgets_outlined,
                    accentColor: Color(0xFF8E44AD),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              Text(
                'Current milestone',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.rocket_launch_outlined,
                            color: Color(0xFF536DFE),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Application foundation',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Establish the project structure, application '
                        'architecture, reusable components and development '
                        'environment.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Center(
                child: Text(
                  'Build. Learn. Evolve.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
