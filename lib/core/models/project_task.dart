
enum TaskStatus { pending, inProgress, completed }

enum TaskPriority { low, medium, high }

const Object _unchangedDueDate = Object();

class ProjectTask {
  final String id;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueDate;

  const ProjectTask({
    required this.id,
    required this.title,
    required this.description,
    this.status = TaskStatus.pending,
    this.priority = TaskPriority.medium,
    this.dueDate,
  });

  ProjectTask copyWith({
    TaskStatus? status,
    TaskPriority? priority,
    Object? dueDate = _unchangedDueDate,
  }) {
    return ProjectTask(
      id: id,
      title: title,
      description: description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: identical(dueDate, _unchangedDueDate)
          ? this.dueDate
          : dueDate as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status.name,
    'priority': priority.name,
    'dueDate': dueDate == null
        ? null
        : '${dueDate!.year.toString().padLeft(4, '0')}-'
            '${dueDate!.month.toString().padLeft(2, '0')}-'
            '${dueDate!.day.toString().padLeft(2, '0')}',
  };

  factory ProjectTask.fromJson(Map<String, dynamic> json) {
    final rawDueDate = json['dueDate'] ?? json['due_date'];

    return ProjectTask(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      status: TaskStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => TaskStatus.pending,
      ),
      priority: TaskPriority.values.firstWhere(
        (value) => value.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      dueDate: rawDueDate == null
          ? null
          : DateTime.tryParse(rawDueDate.toString()),
    );
  }
}
