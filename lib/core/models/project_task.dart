enum TaskStatus { pending, inProgress, completed }

class ProjectTask {
  final String id;
  final String title;
  final String description;
  final TaskStatus status;

  const ProjectTask({
    required this.id,
    required this.title,
    required this.description,
    this.status = TaskStatus.pending,
  });

  ProjectTask copyWith({TaskStatus? status}) {
    return ProjectTask(
      id: id,
      title: title,
      description: description,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status.name,
  };

  factory ProjectTask.fromJson(Map<String, dynamic> json) {
    return ProjectTask(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      status: TaskStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => TaskStatus.pending,
      ),
    );
  }
}
