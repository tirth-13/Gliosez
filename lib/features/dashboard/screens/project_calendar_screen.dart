import 'package:material_ui/material_ui.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../providers/project_controller.dart';
import '../widgets/task_editor_dialog.dart';

enum _CalendarMode { month, week, day }

class ProjectCalendarScreen extends StatefulWidget {
  final Project project;
  final ProjectController controller;

  const ProjectCalendarScreen({
    super.key,
    required this.project,
    required this.controller,
  });

  @override
  State<ProjectCalendarScreen> createState() => _ProjectCalendarScreenState();
}

class _ProjectCalendarScreenState extends State<ProjectCalendarScreen> {
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime _focusedDate = DateUtils.dateOnly(DateTime.now());

  _CalendarMode _mode = _CalendarMode.month;
  TaskStatus? _statusFilter;
  TaskPriority? _priorityFilter;
  String? _milestoneFilter;

  DateTime _dateOnly(DateTime date) => DateUtils.dateOnly(date);

  bool _sameDay(DateTime a, DateTime b) => _dateOnly(a) == _dateOnly(b);

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _monthName(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildMilestoneSchedule() {
    final milestones =
        widget.project.milestones
            .where((milestone) => milestone.isScheduled)
            .toList()
          ..sort((a, b) {
            final aDate = a.startDate ?? a.targetDate!;
            final bDate = b.startDate ?? b.targetDate!;
            return aDate.compareTo(bDate);
          });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Milestone timeline',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (milestones.isEmpty)
              const Text(
                'No milestones scheduled yet. Add start or target dates '
                'from the Milestones section.',
              )
            else
              ...milestones.map((milestone) {
                final schedule = [
                  if (milestone.startDate != null)
                    'Start ${_formatDate(milestone.startDate!)}',
                  if (milestone.targetDate != null)
                    'Target ${_formatDate(milestone.targetDate!)}',
                ].join('  •  ');

                final status = milestone.isOverdue
                    ? 'Overdue'
                    : milestone.progress >= 1
                    ? 'Completed'
                    : 'Scheduled';

                final statusColor = milestone.isOverdue
                    ? Colors.red
                    : milestone.progress >= 1
                    ? Colors.green
                    : Colors.blue;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              milestone.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        schedule,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: milestone.progress,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  List<({Milestone milestone, ProjectTask task})> get _allTasks {
    return [
      for (final milestone in widget.project.milestones)
        for (final task in milestone.tasks) (milestone: milestone, task: task),
    ];
  }

  List<({Milestone milestone, ProjectTask task})> get _selectedDayTasks {
    return _allTasks.where((entry) {
      final dueDate = entry.task.dueDate;
      if (dueDate == null || !_sameDay(dueDate, _selectedDate)) {
        return false;
      }

      if (_statusFilter != null && entry.task.status != _statusFilter) {
        return false;
      }

      if (_priorityFilter != null && entry.task.priority != _priorityFilter) {
        return false;
      }

      if (_milestoneFilter != null && entry.milestone.id != _milestoneFilter) {
        return false;
      }

      return true;
    }).toList()..sort((a, b) {
      final priorityOrder = {
        TaskPriority.high: 0,
        TaskPriority.medium: 1,
        TaskPriority.low: 2,
      };

      return priorityOrder[a.task.priority]!.compareTo(
        priorityOrder[b.task.priority]!,
      );
    });
  }

  List<({Milestone milestone, ProjectTask task})> _tasksOn(DateTime date) {
    return _allTasks.where((entry) {
      return entry.task.dueDate != null && _sameDay(entry.task.dueDate!, date);
    }).toList();
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = _dateOnly(date);
      _focusedDate = _dateOnly(date);
    });
  }

  void _moveCalendar(int amount) {
    setState(() {
      switch (_mode) {
        case _CalendarMode.month:
          _focusedDate = DateTime(
            _focusedDate.year,
            _focusedDate.month + amount,
          );
          break;
        case _CalendarMode.week:
          _focusedDate = _focusedDate.add(Duration(days: amount * 7));
          break;
        case _CalendarMode.day:
          _focusedDate = _focusedDate.add(Duration(days: amount));
          break;
      }
    });
  }

  Future<void> _createTask() async {
    if (widget.project.milestones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a milestone before adding tasks.'),
        ),
      );
      return;
    }

    String? selectedMilestoneId =
        _milestoneFilter ?? widget.project.milestones.first.id;

    final milestoneId = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Choose milestone'),
              content: SizedBox(
                width: double.maxFinite,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedMilestoneId,
                  decoration: const InputDecoration(
                    labelText: 'Milestone',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.project.milestones.map((milestone) {
                    return DropdownMenuItem<String>(
                      value: milestone.id,
                      child: Text(
                        milestone.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedMilestoneId = value;
                    });
                  },
                ),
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

    if (milestoneId == null || !mounted) return;

    final task = await showDialog<ProjectTask>(
      context: context,
      builder: (_) => TaskEditorDialog(initialDueDate: _selectedDate),
    );

    if (task == null || !mounted) return;

    await widget.controller.addTask(milestoneId: milestoneId, task: task);
  }

  Future<void> _editTask(Milestone milestone, ProjectTask task) async {
    final updated = await showDialog<ProjectTask>(
      context: context,
      builder: (_) => TaskEditorDialog(task: task),
    );

    if (updated == null || !mounted) return;

    await widget.controller.updateTask(
      milestoneId: milestone.id,
      updatedTask: updated,
    );
  }

  Future<void> _deleteTask(Milestone milestone, ProjectTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete "${task.title}"?'),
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

    if (confirmed != true) return;

    await widget.controller.deleteTask(
      milestoneId: milestone.id,
      taskId: task.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedTasks = _selectedDayTasks;

    final overdueCount = _allTasks.where((entry) {
      final date = entry.task.dueDate;
      return date != null &&
          entry.task.status != TaskStatus.completed &&
          _dateOnly(date).isBefore(_dateOnly(DateTime.now()));
    }).length;

    final upcomingCount = _allTasks.where((entry) {
      final date = entry.task.dueDate;
      return date != null &&
          entry.task.status != TaskStatus.completed &&
          _dateOnly(date).isAfter(_dateOnly(DateTime.now()));
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Project calendar',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text('Plan and manage your scheduled tasks.'),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _createTask,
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
            _CalendarSummary(
              label: 'Scheduled',
              value: '${_allTasks.where((e) => e.task.dueDate != null).length}',
              icon: Icons.event,
            ),
            _CalendarSummary(
              label: 'Overdue',
              value: '$overdueCount',
              icon: Icons.warning_amber,
            ),
            _CalendarSummary(
              label: 'Upcoming',
              value: '$upcomingCount',
              icon: Icons.upcoming,
            ),
          ],
        ),

        _buildMilestoneSchedule(),
        const SizedBox(height: 24),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous',
                      onPressed: () => _moveCalendar(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _mode == _CalendarMode.month
                              ? _monthName(_focusedDate)
                              : _mode == _CalendarMode.week
                              ? 'Week of ${_formatDate(_weekStart)}'
                              : _formatDate(_selectedDate),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next',
                      onPressed: () => _moveCalendar(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                    TextButton(
                      onPressed: () {
                        final today = _dateOnly(DateTime.now());
                        setState(() {
                          _selectedDate = today;
                          _focusedDate = today;
                        });
                      },
                      child: const Text('Today'),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                ToggleButtons(
                  isSelected: [
                    _mode == _CalendarMode.month,
                    _mode == _CalendarMode.week,
                    _mode == _CalendarMode.day,
                  ],
                  onPressed: (index) {
                    setState(() {
                      _mode = _CalendarMode.values[index];
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  children: const [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: Text('Month'),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: Text('Week'),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: Text('Day'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                if (_mode == _CalendarMode.month)
                  _buildMonthView()
                else if (_mode == _CalendarMode.week)
                  _buildWeekView()
                else
                  _buildDayView(),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        const Text(
          'Tasks for selected date',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          _formatDate(_selectedDate),
          style: TextStyle(color: Colors.grey.shade700),
        ),

        const SizedBox(height: 14),

        _buildFilters(),

        const SizedBox(height: 14),

        if (selectedTasks.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: Text('No scheduled tasks match this date and filters.'),
              ),
            ),
          )
        else
          ...selectedTasks.map(
            (entry) => _buildTaskCard(entry.milestone, entry.task),
          ),
      ],
    );
  }

  DateTime get _weekStart {
    return _dateOnly(_focusedDate)
        .subtract(Duration(days: _focusedDate.weekday - 1));
  }

  Widget _buildMonthView() {
    final firstDay = DateTime(_focusedDate.year, _focusedDate.month, 1);

    final gridStart = firstDay.subtract(Duration(days: firstDay.weekday - 1));

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        Row(
          children: weekdays.map((day) {
            return Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    day,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 42,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 72,
          ),
          itemBuilder: (context, index) {
            final date = gridStart.add(Duration(days: index));
            return _buildDateCell(
              date,
              inCurrentMonth: date.month == _focusedDate.month,
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeekView() {
    return Row(
      children: List.generate(7, (index) {
        final date = _weekStart.add(Duration(days: index));
        return Expanded(child: _buildDateCell(date));
      }),
    );
  }

  Widget _buildDayView() {
    final tasks = _tasksOn(_selectedDate);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            _formatDate(_selectedDate),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('${tasks.length} scheduled tasks'),
        ],
      ),
    );
  }

  Widget _buildDateCell(DateTime date, {bool inCurrentMonth = true}) {
    final tasks = _tasksOn(date);
    final selected = _sameDay(date, _selectedDate);
    final today = _sameDay(date, DateTime.now());

    return InkWell(
      onTap: () => _selectDate(date),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer
              : today
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : null,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                )
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontWeight: selected || today
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: inCurrentMonth ? null : Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 5),
            if (tasks.isNotEmpty)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 2,
                children: List.generate(
                  tasks.length > 3 ? 3 : tasks.length,
                  (_) => Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<TaskStatus?>(
            initialValue: _statusFilter,
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('All statuses')),
              ...TaskStatus.values.map(
                (status) =>
                    DropdownMenuItem(value: status, child: Text(status.name)),
              ),
            ],
            onChanged: (value) {
              setState(() => _statusFilter = value);
            },
          ),
        ),
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<TaskPriority?>(
            initialValue: _priorityFilter,
            decoration: const InputDecoration(
              labelText: 'Priority',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('All priorities'),
              ),
              ...TaskPriority.values.map(
                (priority) => DropdownMenuItem(
                  value: priority,
                  child: Text(priority.name),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _priorityFilter = value);
            },
          ),
        ),

        SizedBox(
          width: 220,
          child: DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: _milestoneFilter,
            decoration: const InputDecoration(
              labelText: 'Milestone',
              border: OutlineInputBorder(),
            ),
            selectedItemBuilder: (context) {
              return [
                const Text(
                  'All milestones',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                ...widget.project.milestones.map(
                  (milestone) => Text(
                    milestone.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ];
            },
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All milestones'),
              ),
              ...widget.project.milestones.map(
                (milestone) => DropdownMenuItem<String?>(
                  value: milestone.id,
                  child: Text(
                    milestone.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (value) {
              setState(() => _milestoneFilter = value);
            },
          ),
        ),

        TextButton.icon(
          onPressed: () {
            setState(() {
              _statusFilter = null;
              _priorityFilter = null;
              _milestoneFilter = null;
            });
          },
          icon: const Icon(Icons.filter_alt_off),
          label: const Text('Clear filters'),
        ),
      ],
    );
  }

  Widget _buildTaskCard(Milestone milestone, ProjectTask task) {
    final overdue =
        task.status != TaskStatus.completed &&
        task.dueDate != null &&
        _dateOnly(task.dueDate!).isBefore(_dateOnly(DateTime.now()));

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          task.status == TaskStatus.completed
              ? Icons.check_circle
              : Icons.event_note,
          color: task.status == TaskStatus.completed
              ? Colors.green
              : overdue
              ? Colors.red
              : Colors.blue,
        ),
        title: Text(
          task.title,
          style: TextStyle(
            decoration: task.status == TaskStatus.completed
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        subtitle: Text(
          '${milestone.title} • ${task.priority.name.toUpperCase()}'
          '${overdue ? ' • OVERDUE' : ''}',
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'edit') {
              _editTask(milestone, task);
            } else if (action == 'delete') {
              _deleteTask(milestone, task);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit / reschedule')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}

class _CalendarSummary extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _CalendarSummary({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(avatar: Icon(icon, size: 18), label: Text('$label: $value'));
  }
}
