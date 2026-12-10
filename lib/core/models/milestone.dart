import 'project_task.dart';

class Milestone {
  final String id;
  final String title;
  final String description;
  final List<ProjectTask> tasks;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    this.tasks = const [],
  });

  double get progress {
    if (tasks.isEmpty) return 0;

    final completed = tasks
        .where((task) => task.status == TaskStatus.completed)
        .length;

    return completed / tasks.length;
  }

  
  Milestone copyWith({
    String? title,
    String? description,
    List<ProjectTask>? tasks,
  }) {
    return Milestone(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      tasks: tasks ?? this.tasks,
    );
  }


  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'tasks': tasks.map((task) => task.toJson()).toList(),
  };

  factory Milestone.fromJson(Map<String, dynamic> json) {
    return Milestone(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      tasks: (json['tasks'] as List<dynamic>)
          .map(
            (task) =>
                ProjectTask.fromJson(Map<String, dynamic>.from(task as Map)),
          )
          .toList(),
    );
  }
}
