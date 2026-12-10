import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../../../core/repositories/project_repository.dart';

class ProjectController extends ChangeNotifier {
  final ProjectRepository _repository;

  List<Project> _projects = [];
  String? _selectedProjectId;
  bool _isLoading = true;
  String? _error;

  ProjectController(this._repository) {
    unawaited(loadProject());
  }

  List<Project> get projects => List.unmodifiable(_projects);

  String? get selectedProjectId => _selectedProjectId;

  Project? get project {
    for (final item in _projects) {
      if (item.id == _selectedProjectId) return item;
    }
    return null;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadProject() async {
    _isLoading = true;
    notifyListeners();

    try {
      _projects = await _repository.loadProjects();

      if (_projects.isNotEmpty &&
          !_projects.any((item) => item.id == _selectedProjectId)) {
        _selectedProjectId = _projects.first.id;
      }

      _error = null;
    } catch (exception) {
      _error = exception.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectProject(String projectId) async {
    if (!_projects.any((item) => item.id == projectId)) return;

    _selectedProjectId = projectId;
    notifyListeners();
  }

  Future<void> addProject(Project newProject) async {
    if (_projects.any((item) => item.id == newProject.id)) {
      throw ArgumentError('A project with this ID already exists.');
    }

    _projects = [..._projects, newProject];
    _selectedProjectId = newProject.id;

    notifyListeners();
    await _saveProjects();
  }

  Future<void> updateProject(Project updatedProject) async {
    _projects = _projects.map((item) {
      return item.id == updatedProject.id ? updatedProject : item;
    }).toList();

    notifyListeners();
    await _saveProjects();
  }

  Future<void> deleteProject(String projectId) async {
    _projects = _projects.where((item) => item.id != projectId).toList();

    if (_selectedProjectId == projectId) {
      _selectedProjectId = _projects.isEmpty ? null : _projects.first.id;
    }

    notifyListeners();
    await _saveProjects();
  }

  Future<void> addMilestone(Milestone milestone) async {
    final current = project;
    if (current == null) return;

    final updated = current.copyWith(
      milestones: [...current.milestones, milestone],
    );

    await updateProject(updated);
  }

  Future<void> updateMilestone(Milestone updatedMilestone) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      return milestone.id == updatedMilestone.id ? updatedMilestone : milestone;
    }).toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> deleteMilestone(String milestoneId) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones
        .where((milestone) => milestone.id != milestoneId)
        .toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> addTask({
    required String milestoneId,
    required ProjectTask task,
  }) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(tasks: [...milestone.tasks, task]);
    }).toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> updateTask({
    required String milestoneId,
    required ProjectTask updatedTask,
  }) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(
        tasks: milestone.tasks.map((task) {
          return task.id == updatedTask.id ? updatedTask : task;
        }).toList(),
      );
    }).toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> deleteTask({
    required String milestoneId,
    required String taskId,
  }) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      return milestone.copyWith(
        tasks: milestone.tasks.where((task) => task.id != taskId).toList(),
      );
    }).toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> setTaskCompleted({
    required String milestoneId,
    required String taskId,
    required bool completed,
  }) async {
    final current = project;
    if (current == null) return;

    final milestones = current.milestones.map((milestone) {
      if (milestone.id != milestoneId) return milestone;

      final tasks = milestone.tasks.map((task) {
        if (task.id != taskId) return task;

        return task.copyWith(
          status: completed ? TaskStatus.completed : TaskStatus.pending,
        );
      }).toList();

      return milestone.copyWith(tasks: tasks);
    }).toList();

    await updateProject(current.copyWith(milestones: milestones));
  }

  Future<void> _saveProjects() async {
    try {
      await _repository.saveProjects(_projects);
      _error = null;
    } catch (exception) {
      _error = 'Could not save projects: $exception';
      notifyListeners();
    }
  }
}
