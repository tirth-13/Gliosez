import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../../../core/repositories/project_repository.dart';

enum SyncStatus { loading, saved, saving, failed }

class ProjectController extends ChangeNotifier {
  final ProjectRepository _repository;

  List<Project> _projects = [];
  String? _selectedProjectId;

  bool _isLoading = true;
  String? _error;

  SyncStatus _syncStatus = SyncStatus.loading;

  // Prevent simultaneous database writes.
  Future<void> _saveQueue = Future.value();

  bool _disposed = false;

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

  SyncStatus get syncStatus => _syncStatus;

  bool get isSaving => _syncStatus == SyncStatus.saving;

  bool get hasSyncError => _syncStatus == SyncStatus.failed;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> loadProject() async {
    _isLoading = true;
    _syncStatus = SyncStatus.loading;
    _notify();

    try {
      _projects = await _repository.loadProjects();

      if (_projects.isNotEmpty &&
          !_projects.any((item) => item.id == _selectedProjectId)) {
        _selectedProjectId = _projects.first.id;
      }

      if (_repository.lastSyncError != null) {
        _error =
            'Your local changes were recovered, but cloud synchronization failed: '
            '${_repository.lastSyncError}';

        _syncStatus = SyncStatus.failed;
      } else {
        _error = null;
        _syncStatus = SyncStatus.saved;
      }
    } catch (exception) {
      _error = 'Could not load projects: $exception';
      _syncStatus = SyncStatus.failed;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<void> selectProject(String projectId) async {
    if (!_projects.any((item) => item.id == projectId)) return;

    _selectedProjectId = projectId;
    _notify();
  }

  Future<void> addProject(Project newProject) async {
    if (_projects.any((item) => item.id == newProject.id)) {
      throw ArgumentError('A project with this ID already exists.');
    }

    _projects = [..._projects, newProject];
    _selectedProjectId = newProject.id;

    _notify();

    await _saveProjects();
  }

  Future<void> updateProject(Project updatedProject) async {
    _projects = _projects.map((item) {
      return item.id == updatedProject.id ? updatedProject : item;
    }).toList();

    _notify();

    await _saveProjects();
  }

  Future<void> deleteProject(String projectId) async {
    _projects = _projects.where((item) => item.id != projectId).toList();

    if (_selectedProjectId == projectId) {
      _selectedProjectId = _projects.isEmpty ? null : _projects.first.id;
    }

    _notify();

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
    // Capture the latest project state for this save operation.
    final snapshot = List<Project>.unmodifiable(_projects);

    _syncStatus = SyncStatus.saving;
    _error = null;
    _notify();

    // Queue saves so database requests execute sequentially.
    final operation = _saveQueue.then((_) async {
      await _repository.saveProjects(snapshot);
    });

    // Keep the queue usable even if one save fails.
    _saveQueue = operation.catchError((Object exception) {
      // The original operation still reports its error below.
    });

    try {
      await operation;

      // A successful older snapshot must not mark newer unsaved
      // changes as saved.
      if (listEquals(snapshot, _projects)) {
        _syncStatus = SyncStatus.saved;
        _error = null;
      }
    } catch (exception) {
      _syncStatus = SyncStatus.failed;
      _error = 'Could not save projects: $exception';
    }

    _notify();
  }

  // Retry synchronization using the latest application state.
  Future<void> retrySync() async {
    await _saveProjects();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
