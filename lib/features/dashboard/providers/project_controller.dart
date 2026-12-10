import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../../../core/repositories/project_repository.dart';

class ProjectController extends ChangeNotifier {
  final ProjectRepository _repository;

  Project? _project;
  bool _isLoading = true;
  String? _error;

  ProjectController(this._repository) {
    unawaited(loadProject());
  }

  Project? get project => _project;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadProject() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _project = await _repository.loadProject();
    } catch (exception) {
      _error = exception.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setTaskCompleted({
    required String milestoneId,
    required String taskId,
    required bool completed,
  }) async {
    final currentProject = _project;
    if (currentProject == null) return;

    final updatedMilestones = currentProject.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      final updatedTasks = milestone.tasks.map((task) {
        if (task.id != taskId) return task;

        return task.copyWith(
          status: completed ? TaskStatus.completed : TaskStatus.pending,
        );
      }).toList();

      return milestone.copyWith(tasks: updatedTasks);
    }).toList();

    _project = currentProject.copyWith(milestones: updatedMilestones);

    notifyListeners();

    try {
      await _repository.saveProject(_project!);
      _error = null;
    } catch (exception) {
      _error = 'Could not save project: $exception';
      notifyListeners();
    }
  }

  Future<void> addTask({
    required String milestoneId,
    required ProjectTask task,
  }) async {
    final current = _project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(tasks: [...milestone.tasks, task]);
    }).toList();

    _project = current.copyWith(milestones: milestones);
    notifyListeners();
    await _saveCurrentProject();
  }

  Future<void> updateTask({
    required String milestoneId,
    required ProjectTask updatedTask,
  }) async {
    final current = _project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(
        tasks: milestone.tasks.map((task) {
          return task.id == updatedTask.id ? updatedTask : task;
        }).toList(),
      );
    }).toList();

    _project = current.copyWith(milestones: milestones);
    notifyListeners();
    await _saveCurrentProject();
  }

  Future<void> deleteTask({
    required String milestoneId,
    required String taskId,
  }) async {
    final current = _project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(
        tasks: milestone.tasks.where((task) => task.id != taskId).toList(),
      );
    }).toList();

    _project = current.copyWith(milestones: milestones);
    notifyListeners();
    await _saveCurrentProject();
  }

  Future<void> _saveCurrentProject() async {
    try {
      await _repository.saveProject(_project!);
      _error = null;
    } catch (exception) {
      _error = 'Could not save project: $exception';
      notifyListeners();
    }
  }

  Future<void> addMilestone(Milestone milestone) async {
    final current = _project;
    if (current == null) return;

    _project = current.copyWith(
      milestones: [...current.milestones, milestone],
    );

    notifyListeners();
    await _saveCurrentProject();
  }

  Future<void> updateMilestone(Milestone updatedMilestone) async {
    final current = _project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      return milestone.id == updatedMilestone.id
          ? updatedMilestone
          : milestone;
    }).toList();

    _project = current.copyWith(milestones: milestones);

    notifyListeners();
    await _saveCurrentProject();
  }

  Future<void> deleteMilestone(String milestoneId) async {
    final current = _project;
    if (current == null) return;

    _project = current.copyWith(
      milestones: current.milestones
          .where((milestone) => milestone.id != milestoneId)
          .toList(),
    );

    notifyListeners();
    await _saveCurrentProject();
  }

}
