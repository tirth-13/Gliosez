import 'milestone.dart';
import 'project_task.dart';

class Project {
  final String id;
  final String name;
  final String description;
  final List<Milestone> milestones;

  const Project({
    required this.id,
    required this.name,
    required this.description,
    this.milestones = const [],
  });

  int get totalTasks =>
      milestones.fold(0, (total, milestone) => total + milestone.tasks.length);

  int get completedTasks => milestones.fold(
    0,
    (total, milestone) =>
        total +
        milestone.tasks
            .where((task) => task.status == TaskStatus.completed)
            .length,
  );

  double get progress => totalTasks == 0 ? 0 : completedTasks / totalTasks;

  Project copyWith({
    String? name,
    String? description,
    List<Milestone>? milestones,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      milestones: milestones ?? this.milestones,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'milestones': milestones.map((milestone) => milestone.toJson()).toList(),
  };

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      milestones: (json['milestones'] as List<dynamic>)
          .map(
            (milestone) =>
                Milestone.fromJson(Map<String, dynamic>.from(milestone as Map)),
          )
          .toList(),
    );
  }
}
