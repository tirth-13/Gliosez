import 'project_task.dart';

import 'package:material_ui/material_ui.dart';

const Object _unchangedMilestoneDate = Object();

class Milestone {
  final String id;
  final String title;
  final String description;
  final List<ProjectTask> tasks;
  final DateTime? startDate;
  final DateTime? targetDate;

  const Milestone({
    required this.id,
    required this.title,
    required this.description,
    this.tasks = const [],
    this.startDate,
    this.targetDate,
  });

  double get progress {
    if (tasks.isEmpty) return 0;

    final completed = tasks
        .where((task) => task.status == TaskStatus.completed)
        .length;

    return completed / tasks.length;
  }

  bool get isScheduled => startDate != null || targetDate != null;

  bool get isOverdue {
    if (targetDate == null || progress >= 1) return false;

    final today = DateUtils.dateOnly(DateTime.now());
    return DateUtils.dateOnly(targetDate!).isBefore(today);
  }

  Milestone copyWith({
    String? title,
    String? description,
    List<ProjectTask>? tasks,
    Object? startDate = _unchangedMilestoneDate,
    Object? targetDate = _unchangedMilestoneDate,
  }) {
    return Milestone(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      tasks: tasks ?? this.tasks,
      startDate: identical(startDate, _unchangedMilestoneDate)
          ? this.startDate
          : startDate as DateTime?,
      targetDate: identical(targetDate, _unchangedMilestoneDate)
          ? this.targetDate
          : targetDate as DateTime?,
    );
  }

  String? _dateToJson(DateTime? date) {
    if (date == null) return null;

    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'startDate': _dateToJson(startDate),
    'targetDate': _dateToJson(targetDate),
    'tasks': tasks.map((task) => task.toJson()).toList(),
  };

  factory Milestone.fromJson(Map<String, dynamic> json) {
    final rawStartDate = json['startDate'] ?? json['start_date'];
    final rawTargetDate = json['targetDate'] ?? json['target_date'];

    return Milestone(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: rawStartDate == null
          ? null
          : DateTime.tryParse(rawStartDate.toString()),
      targetDate: rawTargetDate == null
          ? null
          : DateTime.tryParse(rawTargetDate.toString()),
      tasks: (json['tasks'] as List<dynamic>? ?? [])
          .map(
            (task) =>
                ProjectTask.fromJson(Map<String, dynamic>.from(task as Map)),
          )
          .toList(),
    );
  }
}
