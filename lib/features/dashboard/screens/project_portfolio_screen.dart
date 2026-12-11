import 'package:material_ui/material_ui.dart';

import '../../../core/models/project.dart';
import '../providers/project_controller.dart';
import '../widgets/project_editor_dialog.dart';

class ProjectPortfolioScreen extends StatefulWidget {
  final ProjectController controller;

  const ProjectPortfolioScreen({super.key, required this.controller});

  @override
  State<ProjectPortfolioScreen> createState() => _ProjectPortfolioScreenState();
}

class _ProjectPortfolioScreenState extends State<ProjectPortfolioScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Project> _filteredProjects(List<Project> projects) {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return projects;

    return projects.where((project) {
      return project.name.toLowerCase().contains(query) ||
          project.description.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _createProject() async {
    final project = await showDialog<Project>(
      context: context,
      builder: (_) => const ProjectEditorDialog(),
    );

    if (!mounted || project == null) return;

    await widget.controller.addProject(project);
  }

  Future<void> _editProject(Project project) async {
    final updatedProject = await showDialog<Project>(
      context: context,
      builder: (_) => ProjectEditorDialog(project: project),
    );

    if (!mounted || updatedProject == null) return;

    await widget.controller.updateProject(updatedProject);
  }

  Future<void> _deleteProject(Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete project?'),
          content: Text(
            'Delete "${project.name}" and all its milestones '
            'and tasks? This action cannot be undone.',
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
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await widget.controller.deleteProject(project.id);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, child) {
        final controller = widget.controller;
        final projects = _filteredProjects(controller.projects);

        return Scaffold(
          backgroundColor: const Color(0xFFF5F6FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: const Row(
              children: [
                Icon(
                  Icons.dashboard_customize_rounded,
                  color: Color(0xFF536DFE),
                ),
                SizedBox(width: 12),
                Text(
                  'Gliosez',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF20243A),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh projects',
                onPressed: controller.loadProject,
                icon: const Icon(Icons.refresh),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(controller),
                    const SizedBox(height: 28),

                    if (controller.error != null) _buildError(controller),

                    _buildSummary(controller.projects),
                    const SizedBox(height: 28),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your projects',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF20243A),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 280,
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() {
                                _searchQuery = value;
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Search projects',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchQuery.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchQuery = '';
                                        });
                                      },
                                      icon: const Icon(Icons.clear),
                                    ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    if (controller.projects.isEmpty)
                      _buildEmptyState()
                    else if (projects.isEmpty)
                      _buildNoSearchResults()
                    else
                      _buildProjectGrid(projects),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(ProjectController controller) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;

        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Workspace',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Color(0xFF20243A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Manage all your projects in one place.',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
            ),
          ],
        );

        final createButton = FilledButton.icon(
          onPressed: _createProject,
          icon: const Icon(Icons.add),
          label: const Text('New project'),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 18), createButton],
          );
        }

        return Row(
          children: [
            Expanded(child: title),
            createButton,
          ],
        );
      },
    );
  }

  Widget _buildError(ProjectController controller) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Colors.deepOrange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              controller.error!,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (controller.syncStatus == SyncStatus.failed)
            TextButton(
              onPressed: controller.retrySync,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary(List<Project> projects) {
    final totalTasks = projects.fold<int>(
      0,
      (sum, project) => sum + project.totalTasks,
    );

    final completedTasks = projects.fold<int>(
      0,
      (sum, project) => sum + project.completedTasks,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 550 ? 1 : 3;
        final cardWidth = (constraints.maxWidth - (columns - 1) * 16) / columns;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _SummaryCard(
              width: cardWidth,
              title: 'Total projects',
              value: '${projects.length}',
              icon: Icons.folder_outlined,
            ),
            _SummaryCard(
              width: cardWidth,
              title: 'Total tasks',
              value: '$totalTasks',
              icon: Icons.checklist_rounded,
            ),
            _SummaryCard(
              width: cardWidth,
              title: 'Completed tasks',
              value: '$completedTasks',
              icon: Icons.task_alt_rounded,
            ),
          ],
        );
      },
    );
  }

  Widget _buildProjectGrid(List<Project> projects) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050
            ? 3
            : constraints.maxWidth >= 650
            ? 2
            : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: projects.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 18,
            mainAxisSpacing: 18,
            mainAxisExtent: 235,
          ),
          itemBuilder: (context, index) {
            final project = projects[index];

            return _ProjectCard(
              project: project,
              onOpen: () => widget.controller.selectProject(project.id),
              onEdit: () => _editProject(project),
              onDelete: () => _deleteProject(project),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.folder_open_rounded,
            size: 64,
            color: Color(0xFF536DFE),
          ),
          const SizedBox(height: 18),
          const Text(
            'Your workspace is empty',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            'Create your first project to start organizing '
            'your milestones and tasks.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _createProject,
            icon: const Icon(Icons.add),
            label: const Text('Create your first project'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResults() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off, size: 44),
          SizedBox(height: 12),
          Text(
            'No projects found',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 6),
          Text('Try a different project name or description.'),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;

  const _SummaryCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF536DFE), size: 25),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final progress = project.progress;

    return Card(
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF0FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.folder_rounded,
                      color: Color(0xFF536DFE),
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit project')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete project'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                project.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF20243A),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  project.description.isEmpty
                      ? 'No description added.'
                      : project.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ),
              Row(
                children: [
                  Text(
                    '${project.milestones.length} milestones',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${project.totalTasks} tasks',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const Spacer(),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF536DFE),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE8EAF2),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF536DFE),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Open project',
                    style: TextStyle(
                      color: Color(0xFF536DFE),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(width: 5),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: Color(0xFF536DFE),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
