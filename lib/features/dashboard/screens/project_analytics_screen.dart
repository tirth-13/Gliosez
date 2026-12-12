import 'package:material_ui/material_ui.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';

class ProjectAnalyticsScreen extends StatelessWidget {
  final Project project;

  const ProjectAnalyticsScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    final tasks = project.milestones
        .expand((milestone) => milestone.tasks)
        .toList();

    final total = tasks.length;
    final completed = tasks
        .where((task) => task.status == TaskStatus.completed)
        .length;
    final inProgress = tasks
        .where((task) => task.status == TaskStatus.inProgress)
        .length;
    final pending = tasks
        .where((task) => task.status == TaskStatus.pending)
        .length;

    final remaining = total - completed;
    final emptyMilestones = project.milestones
        .where((milestone) => milestone.tasks.isEmpty)
        .length;

    final scheduledMilestones = project.milestones
        .where((milestone) => milestone.isScheduled)
        .length;

    final overdueMilestones = project.milestones
        .where((milestone) => milestone.isOverdue)
        .length;

    final upcomingMilestones = project.milestones.where((milestone) {
      final targetDate = milestone.targetDate;
      if (targetDate == null || milestone.progress >= 1) return false;

      return !DateUtils.dateOnly(targetDate)
          .isBefore(DateUtils.dateOnly(DateTime.now()));
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Project analytics',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          'Understand your project progress and workload.',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 24),

        _buildProgressOverview(context, completed, total),

        const SizedBox(height: 28),

        const Text(
          'Task performance',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),

        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 850
                ? 4
                : constraints.maxWidth >= 500
                ? 2
                : 1;

            final cardWidth =
                (constraints.maxWidth - (columns - 1) * 14) / columns;

            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _MetricCard(
                  width: cardWidth,
                  title: 'Total tasks',
                  value: '$total',
                  icon: Icons.checklist,
                  color: Colors.blue,
                ),
                _MetricCard(
                  width: cardWidth,
                  title: 'Completed',
                  value: '$completed',
                  icon: Icons.task_alt,
                  color: Colors.green,
                ),
                _MetricCard(
                  width: cardWidth,
                  title: 'In progress',
                  value: '$inProgress',
                  icon: Icons.pending_actions,
                  color: Colors.orange,
                ),
                _MetricCard(
                  width: cardWidth,
                  title: 'Remaining',
                  value: '$remaining',
                  icon: Icons.hourglass_empty,
                  color: Colors.deepPurple,
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 28),

        const Text(
          'Task status distribution',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _StatusRow(
                  label: 'Completed',
                  count: completed,
                  total: total,
                  color: Colors.green,
                ),
                const SizedBox(height: 20),
                _StatusRow(
                  label: 'In progress',
                  count: inProgress,
                  total: total,
                  color: Colors.orange,
                ),
                const SizedBox(height: 20),
                _StatusRow(
                  label: 'Pending',
                  count: pending,
                  total: total,
                  color: Colors.blue,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 28),

        const Text(
          'Milestone performance',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          '${project.milestones.length} milestones • '
          '$emptyMilestones without tasks',
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 14),

        if (project.milestones.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('No milestones have been created yet.'),
              ),
            ),
          )
        else
          ...project.milestones.map(_buildMilestoneCard),

        const SizedBox(height: 28),

        const Text(
          'Project health',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HealthRow(
                  label: 'Completed tasks',
                  value: '$completed / $total',
                ),
                const Divider(height: 24),
                _HealthRow(label: 'Remaining tasks', value: '$remaining'),
                const Divider(height: 24),
                _HealthRow(
                  label: 'Milestones without tasks',
                  value: '$emptyMilestones',
                ),
                const Divider(height: 24),
                _HealthRow(
                  label: 'Overall completion',
                  value: '${(project.progress * 100).round()}%',
                ),

                const Divider(height: 24),
                _HealthRow(
                  label: 'Scheduled milestones',
                  value: '$scheduledMilestones / ${project.milestones.length}',
                ),
                const Divider(height: 24),
                _HealthRow(
                  label: 'Overdue milestones',
                  value: '$overdueMilestones',
                ),
                const Divider(height: 24),
                _HealthRow(
                  label: 'Upcoming milestones',
                  value: '$upcomingMilestones',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressOverview(
    BuildContext context,
    int completed,
    int total,
  ) {
    final progress = project.progress;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 450;

            final indicator = SizedBox(
              width: 110,
              height: 110,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey.shade200,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );

            final details = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall project progress',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '$completed of $total tasks completed.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                Text(
                  total == 0
                      ? 'Add tasks to start measuring progress.'
                      : progress == 1
                      ? 'All project tasks are completed.'
                      : 'Keep working towards project completion.',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            );

            return compact
                ? Column(
                    children: [indicator, const SizedBox(height: 20), details],
                  )
                : Row(
                    children: [
                      indicator,
                      const SizedBox(width: 28),
                      Expanded(child: details),
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _buildMilestoneCard(Milestone milestone) {
    final completed = milestone.tasks
        .where((task) => task.status == TaskStatus.completed)
        .length;

    final total = milestone.tasks.length;
    final progress = milestone.progress;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    milestone.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (milestone.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                milestone.description,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            Text(
              total == 0
                  ? 'No tasks assigned'
                  : '$completed of $total tasks completed',
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 14),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(title, style: TextStyle(color: Colors.grey.shade700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _StatusRow({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              '$count (${(ratio * 100).round()}%)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: ratio,
          minHeight: 9,
          color: color,
          backgroundColor: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
      ],
    );
  }
}

class _HealthRow extends StatelessWidget {
  final String label;
  final String value;

  const _HealthRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
