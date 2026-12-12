import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../providers/project_controller.dart';
import '../widgets/dashboard_stat_card.dart';
import '../widgets/task_editor_dialog.dart';
import '../widgets/milestone_editor_dialog.dart';
import '../widgets/project_editor_dialog.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'project_portfolio_screen.dart';
import 'project_analytics_screen.dart';
import 'project_calendar_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectController>(
      builder: (context, controller, child) {
        if (controller.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final project = controller.project;

        if (project == null) {
          return ProjectPortfolioScreen(controller: controller);
        }

        return _Workspace(
          project: project,
          controller: controller,
          error: controller.error,
        );
      },
    );
  }
}

class _Workspace extends StatefulWidget {
  final Project project;
  final ProjectController controller;
  final String? error;

  const _Workspace({
    required this.project,
    required this.controller,
    required this.error,
  });

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  int _selectedIndex = 0;

  static const _titles = [
    'Overview',
    'Milestones',
    'Tasks',
    'Calendar',
    'Analytics',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F6FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: Row(
              children: [
                if (!isDesktop) ...[
                  const Icon(
                    Icons.dashboard_customize,
                    color: Color(0xFF536DFE),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  _titles[_selectedIndex],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF20243A),
                  ),
                ),
              ],
            ),

            actions: [
              IconButton(
                tooltip: 'All projects',
                onPressed: widget.controller.showWorkspace,
                icon: const Icon(Icons.grid_view_rounded),
              ),

              PopupMenuButton<String>(
                tooltip: 'Switch or manage projects',
                onSelected: (action) async {
                  if (action == 'create') {
                    final newProject = await showDialog<Project>(
                      context: context,
                      builder: (_) => const ProjectEditorDialog(),
                    );

                    if (newProject != null) {
                      await widget.controller.addProject(newProject);
                    }
                  } else if (action == 'edit') {
                    await _editCurrentProject();
                  } else if (action == 'delete') {
                    await _deleteCurrentProject();
                  } else {
                    await widget.controller.selectProject(action);
                  }
                },
                itemBuilder: (context) => [
                  ...widget.controller.projects.map(
                    (project) => PopupMenuItem<String>(
                      value: project.id,
                      child: Row(
                        children: [
                          Icon(
                            project.id == widget.controller.selectedProjectId
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(project.name)),
                        ],
                      ),
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'create',
                    child: ListTile(
                      leading: Icon(Icons.add),
                      title: Text('New project'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit current project'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    enabled: widget.controller.projects.length > 1,
                    child: ListTile(
                      leading: Icon(Icons.delete_outline),
                      title: Text('Delete current project'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.folder_open_outlined),
                      const SizedBox(width: 8),
                      Text(
                        widget.project.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh project',
                onPressed: widget.controller.loadProject,
                icon: const Icon(Icons.refresh),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                },
                icon: const Icon(Icons.logout),
                tooltip: 'Sign out',
              ),
            ],
          ),
          body: Row(
            children: [
              if (isDesktop)
                _DesktopSidebar(
                  selectedIndex: _selectedIndex,
                  onSelected: _selectPage,
                  expanded: constraints.maxWidth >= 1150,
                ),
              Expanded(child: _buildContent(constraints.maxWidth)),
            ],
          ),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectPage,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: 'Overview',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.flag_outlined),
                      selectedIcon: Icon(Icons.flag),
                      label: 'Milestones',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.checklist_outlined),
                      selectedIcon: Icon(Icons.checklist),
                      label: 'Tasks',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month),
                      label: 'Calendar',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.analytics_outlined),
                      selectedIcon: Icon(Icons.analytics),
                      label: 'Analytics',
                    ),
                  ],
                ),
        );
      },
    );
  }

  void _selectPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildContent(double screenWidth) {
    final contentWidth = screenWidth >= 1500 ? 1250.0 : double.infinity;

    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: contentWidth,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(screenWidth >= 900 ? 32 : 20),
          child: switch (_selectedIndex) {
            0 => _OverviewPage(
              project: widget.project,
              controller: widget.controller,
              error: widget.error,
              availableWidth: screenWidth,
            ),
            1 => _MilestonesPage(
              project: widget.project,
              controller: widget.controller,
            ),
            2 => _TasksPage(
              project: widget.project,
              controller: widget.controller,
            ),
            3 => ProjectCalendarScreen(
              project: widget.project,
              controller: widget.controller,
            ),
            4 => ProjectAnalyticsScreen(project: widget.project),
            // TODO: Handle this case.
            int() => throw UnimplementedError(),
          },
        ),
      ),
    );
  }

  Future<void> _editCurrentProject() async {
    final current = widget.controller.project;
    if (current == null) return;

    final updated = await showDialog<Project>(
      context: context,
      builder: (_) => ProjectEditorDialog(project: current),
    );

    if (updated != null) {
      await widget.controller.updateProject(updated);
    }
  }

  Future<void> _deleteCurrentProject() async {
    final current = widget.controller.project;
    if (current == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text(
          'Delete "${current.name}" and all its milestones and tasks?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.controller.deleteProject(current.id);
    }
  }
}

class _DesktopSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool expanded;

  const _DesktopSidebar({
    required this.selectedIndex,
    required this.onSelected,
    required this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: expanded ? 250 : 88,
      color: Colors.white,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.dashboard_customize,
                  color: Color(0xFF536DFE),
                  size: 30,
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  const Text(
                    'GLIOSEZ',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          if (expanded)
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 28, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'WORKSPACE',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
          Expanded(
            child: NavigationRail(
              extended: expanded,
              minWidth: 88,
              minExtendedWidth: 250,
              backgroundColor: Colors.white,
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelected,
              labelType: expanded
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Overview'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.flag_outlined),
                  selectedIcon: Icon(Icons.flag),
                  label: Text('Milestones'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.checklist_outlined),
                  selectedIcon: Icon(Icons.checklist),
                  label: Text('Tasks'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: Text('Calendar'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(Icons.analytics),
                  label: Text('Analytics'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(20),
            child: expanded
                ? const Row(
                    children: [
                      Icon(Icons.code, color: Colors.grey),
                      SizedBox(width: 12),
                      Text(
                        'Flutter • Android',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  )
                : const Icon(Icons.code, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _OverviewPage extends StatelessWidget {
  final Project project;
  final ProjectController controller;
  final String? error;
  final double availableWidth;

  const _OverviewPage({
    required this.project,
    required this.controller,
    required this.error,
    required this.availableWidth,
  });

  @override
  Widget build(BuildContext context) {
    final columns = availableWidth >= 1250
        ? 4
        : availableWidth >= 650
        ? 2
        : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PageHeading(
          title: 'Development overview',
          subtitle:
              'Your workspace for building, learning and tracking progress.',
        ),
        const SizedBox(height: 28),
        _ProjectProgressCard(project: project),
        const SizedBox(height: 30),
        const _SectionHeading(title: 'Project statistics'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: columns == 1 ? 3.0 : 1.65,
          children: [
            DashboardStatCard(
              title: 'Completed tasks',
              value: '${project.completedTasks}',
              icon: Icons.task_alt,
              accentColor: const Color(0xFF16A085),
            ),
            DashboardStatCard(
              title: 'Total tasks',
              value: '${project.totalTasks}',
              icon: Icons.checklist,
              accentColor: const Color(0xFF536DFE),
            ),
            DashboardStatCard(
              title: 'Milestones',
              value: '${project.milestones.length}',
              icon: Icons.flag_outlined,
              accentColor: const Color(0xFFE67E22),
            ),
            DashboardStatCard(
              title: 'Overall progress',
              value: '${(project.progress * 100).round()}%',
              icon: Icons.trending_up,
              accentColor: const Color(0xFF8E44AD),
            ),
          ],
        ),
        const SizedBox(height: 30),
        const _SectionHeading(title: 'Development milestones'),
        const SizedBox(height: 14),
        ...project.milestones.map(
          (milestone) =>
              _MilestoneCard(milestone: milestone, controller: controller),
        ),
        if (error != null) _ErrorMessage(message: error!),
        const SizedBox(height: 30),
        const Center(child: Text('Build. Learn. Evolve.')),
      ],
    );
  }
}

class _MilestonesPage extends StatelessWidget {
  final Project project;
  final ProjectController controller;

  const _MilestonesPage({required this.project, required this.controller});

  Future<void> _createMilestone(BuildContext context) async {
    final milestone = await showDialog<Milestone>(
      context: context,
      builder: (_) => const MilestoneEditorDialog(),
    );

    if (milestone == null) return;

    await controller.addMilestone(milestone);
  }

  Future<void> _editMilestone(BuildContext context, Milestone milestone) async {
    final updated = await showDialog<Milestone>(
      context: context,
      builder: (_) => MilestoneEditorDialog(milestone: milestone),
    );

    if (updated == null) return;

    await controller.updateMilestone(updated);
  }

  Future<void> _deleteMilestone(
    BuildContext context,
    Milestone milestone,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete milestone?'),
        content: Text('Delete "${milestone.title}" and all its tasks?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deleteMilestone(milestone.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: _PageHeading(
                title: 'Milestones',
                subtitle: 'Organize your project into manageable stages.',
              ),
            ),
            FilledButton.icon(
              onPressed: () => _createMilestone(context),
              icon: const Icon(Icons.add),
              label: const Text('New milestone'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (project.milestones.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: Text('No milestones yet. Create your first milestone.'),
              ),
            ),
          ),
        ...project.milestones.map((milestone) {
          final completed = milestone.tasks
              .where((task) => task.status == TaskStatus.completed)
              .length;

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          milestone.title,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'edit') {
                            _editMilestone(context, milestone);
                          } else if (action == 'delete') {
                            _deleteMilestone(context, milestone);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit milestone'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete milestone'),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),
                  Text(milestone.description),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (milestone.startDate != null)
                        _MilestoneScheduleLabel(
                          icon: Icons.play_circle_outline,
                          label:
                              'Starts ${_formatMilestoneDate(milestone.startDate!)}',
                        ),
                      if (milestone.targetDate != null)
                        _MilestoneScheduleLabel(
                          icon: Icons.flag_outlined,
                          label:
                              'Target ${_formatMilestoneDate(milestone.targetDate!)}',
                        ),
                      if (milestone.isOverdue)
                        const _MilestoneScheduleLabel(
                          icon: Icons.warning_amber,
                          label: 'Overdue',
                          color: Colors.red,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$completed / ${milestone.tasks.length} tasks completed',
                      ),
                      Text('${(milestone.progress * 100).round()}%'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: milestone.progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _TasksPage extends StatefulWidget {
  final Project project;
  final ProjectController controller;

  const _TasksPage({required this.project, required this.controller});

  @override
  State<_TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<_TasksPage> {
  final TextEditingController _searchController = TextEditingController();

  TaskStatus? _statusFilter;
  TaskPriority? _priorityFilter;
  String _sortBy = 'dueDate';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createTask(BuildContext context) async {
    if (widget.project.milestones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a milestone before adding tasks.'),
        ),
      );
      return;
    }

    String? selectedMilestoneId = widget.project.milestones.first.id;

    final milestoneId = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Choose milestone'),
              content: DropdownButtonFormField<String>(
                initialValue: selectedMilestoneId,
                decoration: const InputDecoration(
                  labelText: 'Milestone',
                  border: OutlineInputBorder(),
                ),
                items: widget.project.milestones.map((milestone) {
                  return DropdownMenuItem<String>(
                    value: milestone.id,
                    child: Text(milestone.title),
                  );
                }).toList(),
                onChanged: (value) {
                  setDialogState(() {
                    selectedMilestoneId = value;
                  });
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: selectedMilestoneId == null
                      ? null
                      : () => Navigator.pop(dialogContext, selectedMilestoneId),
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );

    if (milestoneId == null || !context.mounted) return;

    final task = await showDialog<ProjectTask>(
      context: context,
      builder: (_) => const TaskEditorDialog(),
    );

    if (task == null || !mounted) return;

    await widget.controller.addTask(milestoneId: milestoneId, task: task);
  }

  Future<void> _editTask(
    BuildContext context,
    String milestoneId,
    ProjectTask task,
  ) async {
    final updatedTask = await showDialog<ProjectTask>(
      context: context,
      builder: (_) => TaskEditorDialog(task: task),
    );

    if (updatedTask != null) {
      await widget.controller.updateTask(
        milestoneId: milestoneId,
        updatedTask: updatedTask,
      );
    }
  }

  Future<void> _deleteTask(
    BuildContext context,
    String milestoneId,
    ProjectTask task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete "${task.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.controller.deleteTask(
        milestoneId: milestoneId,
        taskId: task.id,
      );
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _deadlineLabel(ProjectTask task) {
    final dueDate = task.dueDate;
    if (dueDate == null) return 'No due date';

    final today = DateUtils.dateOnly(DateTime.now());
    final deadline = DateUtils.dateOnly(dueDate);
    final difference = deadline.difference(today).inDays;

    if (task.status == TaskStatus.completed) {
      return 'Due ${_formatDate(deadline)}';
    }
    if (difference < 0) {
      return 'Overdue by ${difference.abs()} '
          '${difference.abs() == 1 ? 'day' : 'days'}';
    }
    if (difference == 0) return 'Due today';
    if (difference == 1) return 'Due tomorrow';

    return 'Due ${_formatDate(deadline)}';
  }

  Color _deadlineColor(ProjectTask task) {
    if (task.dueDate == null || task.status == TaskStatus.completed) {
      return Colors.grey;
    }

    final today = DateUtils.dateOnly(DateTime.now());
    final deadline = DateUtils.dateOnly(task.dueDate!);

    if (deadline.isBefore(today)) return Colors.red;
    if (deadline == today) return Colors.deepOrange;
    return Colors.grey.shade700;
  }

  Color _priorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.low => Colors.green,
      TaskPriority.medium => Colors.orange,
      TaskPriority.high => Colors.red,
    };
  }

  List<({Milestone milestone, ProjectTask task})> _visibleTasks() {
    final query = _searchController.text.trim().toLowerCase();

    final tasks = <({Milestone milestone, ProjectTask task})>[];

    for (final milestone in widget.project.milestones) {
      for (final task in milestone.tasks) {
        if (_statusFilter != null && task.status != _statusFilter) {
          continue;
        }

        if (_priorityFilter != null && task.priority != _priorityFilter) {
          continue;
        }

        if (query.isNotEmpty &&
            !task.title.toLowerCase().contains(query) &&
            !task.description.toLowerCase().contains(query) &&
            !milestone.title.toLowerCase().contains(query)) {
          continue;
        }

        tasks.add((milestone: milestone, task: task));
      }
    }

    tasks.sort((a, b) {
      switch (_sortBy) {
        case 'priority':
          final priorityOrder = {
            TaskPriority.high: 0,
            TaskPriority.medium: 1,
            TaskPriority.low: 2,
          };
          return priorityOrder[a.task.priority]!.compareTo(
            priorityOrder[b.task.priority]!,
          );

        case 'title':
          return a.task.title.toLowerCase().compareTo(
            b.task.title.toLowerCase(),
          );

        case 'status':
          return a.task.status.index.compareTo(b.task.status.index);

        case 'dueDate':
        default:
          if (a.task.dueDate == null && b.task.dueDate == null) return 0;
          if (a.task.dueDate == null) return 1;
          if (b.task.dueDate == null) return -1;
          return a.task.dueDate!.compareTo(b.task.dueDate!);
      }
    });

    return tasks;
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _visibleTasks();

    final allTasks = widget.project.milestones
        .expand((milestone) => milestone.tasks)
        .toList();

    final overdueCount = allTasks.where((task) {
      if (task.status == TaskStatus.completed || task.dueDate == null) {
        return false;
      }

      return DateUtils.dateOnly(task.dueDate!)
          .isBefore(DateUtils.dateOnly(DateTime.now()));
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: _PageHeading(
                title: 'All tasks',
                subtitle: 'Search, prioritize and track your project tasks.',
              ),
            ),
            FilledButton.icon(
              onPressed: () => _createTask(context),
              icon: const Icon(Icons.add),
              label: const Text('New task'),
            ),
          ],
        ),

        const SizedBox(height: 20),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _TaskSummaryChip(label: 'Total', value: allTasks.length),
            _TaskSummaryChip(
              label: 'Completed',
              value: allTasks
                  .where((task) => task.status == TaskStatus.completed)
                  .length,
            ),
            _TaskSummaryChip(label: 'Overdue', value: overdueCount),
          ],
        ),

        const SizedBox(height: 20),

        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search tasks or milestones...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Clear search',
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
              icon: const Icon(Icons.clear),
            ),
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<TaskStatus?>(
                initialValue: _statusFilter,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<TaskStatus?>(
                    value: null,
                    child: Text('All statuses'),
                  ),
                  ...TaskStatus.values.map(
                    (status) => DropdownMenuItem<TaskStatus?>(
                      value: status,
                      child: Text(switch (status) {
                        TaskStatus.pending => 'Pending',
                        TaskStatus.inProgress => 'In Progress',
                        TaskStatus.completed => 'Completed',
                      }),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _statusFilter = value);
                },
              ),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<TaskPriority?>(
                initialValue: _priorityFilter,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<TaskPriority?>(
                    value: null,
                    child: Text('All priorities'),
                  ),
                  ...TaskPriority.values.map(
                    (priority) => DropdownMenuItem<TaskPriority?>(
                      value: priority,
                      child: Text(switch (priority) {
                        TaskPriority.low => 'Low',
                        TaskPriority.medium => 'Medium',
                        TaskPriority.high => 'High',
                      }),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _priorityFilter = value);
                },
              ),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String>(
                initialValue: _sortBy,
                decoration: const InputDecoration(
                  labelText: 'Sort by',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'dueDate', child: Text('Due date')),
                  DropdownMenuItem(value: 'priority', child: Text('Priority')),
                  DropdownMenuItem(value: 'title', child: Text('Title')),
                  DropdownMenuItem(value: 'status', child: Text('Status')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _sortBy = value);
                  }
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${tasks.length} matching tasks',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _statusFilter = null;
                  _priorityFilter = null;
                  _sortBy = 'dueDate';
                });
              },
              icon: const Icon(Icons.filter_alt_off),
              label: const Text('Clear filters'),
            ),
          ],
        ),

        const SizedBox(height: 8),

        if (tasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: Text('No tasks match these filters.')),
            ),
          ),

        ...tasks.map((entry) {
          final milestone = entry.milestone;
          final task = entry.task;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Checkbox(
                value: task.status == TaskStatus.completed,
                onChanged: (value) {
                  if (value == null) return;

                  widget.controller.updateTask(
                    milestoneId: milestone.id,
                    updatedTask: task.copyWith(
                      status: value ? TaskStatus.completed : TaskStatus.pending,
                    ),
                  );
                },
              ),
              title: Text(
                task.title,
                style: TextStyle(
                  decoration: task.status == TaskStatus.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text('Milestone: ${milestone.title}'),
                    Text(
                      'Priority: ${task.priority.name.toUpperCase()}',
                      style: TextStyle(
                        color: _priorityColor(task.priority),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _deadlineLabel(task),
                      style: TextStyle(
                        color: _deadlineColor(task),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(task.status.name),
                  ],
                ),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    _editTask(context, milestone.id, task);
                  } else if (action == 'delete') {
                    _deleteTask(context, milestone.id, task);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _TaskSummaryChip extends StatelessWidget {
  final String label;
  final int value;

  const _TaskSummaryChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const Icon(Icons.checklist, size: 18),
      label: Text('$label: $value'),
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  final Milestone milestone;
  final ProjectController controller;

  const _MilestoneCard({required this.milestone, required this.controller});

  @override
  Widget build(BuildContext context) {
    final completed = milestone.tasks
        .where((task) => task.status == TaskStatus.completed)
        .length;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              milestone.title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(milestone.description),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$completed / ${milestone.tasks.length} tasks'),
                Text('${(milestone.progress * 100).round()}%'),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: milestone.progress,
              minHeight: 7,
              borderRadius: BorderRadius.circular(10),
            ),
            if (milestone.tasks.isNotEmpty) ...[
              const Divider(height: 28),
              ...milestone.tasks.map(
                (task) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: task.status == TaskStatus.completed,
                  onChanged: (value) {
                    if (value == null) return;

                    controller.setTaskCompleted(
                      milestoneId: milestone.id,
                      taskId: task.id,
                      completed: value,
                    );
                  },
                  title: Text(task.title),
                  subtitle: Text(task.description),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProjectProgressCard extends StatelessWidget {
  final Project project;

  const _ProjectProgressCard({required this.project});

  @override
  Widget build(BuildContext context) {
    final percentage = (project.progress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              project.name,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(project.description),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Overall completion'),
                Text(
                  '$percentage%',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: project.progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 10),
            Text(
              '${project.completedTasks} of ${project.totalTasks} tasks completed',
            ),
          ],
        ),
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PageHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Colors.grey.shade700),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  final String message;

  const _ErrorMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

String _formatMilestoneDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

class _MilestoneScheduleLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MilestoneScheduleLabel({
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Colors.grey.shade700;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: effectiveColor),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: effectiveColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
