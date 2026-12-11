import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/milestone.dart';
import '../../../core/models/project.dart';
import '../../../core/models/project_task.dart';
import '../../../core/repositories/project_repository.dart';

enum SyncStatus { loading, saved, saving, failed, conflict }

class ProjectController extends ChangeNotifier {
  final ProjectRepository _repository;

  List<Project> _projects = [];
  String? _selectedProjectId;

  bool _isLoading = true;
  String? _error;

  SyncStatus _syncStatus = SyncStatus.loading;

  // Serializes cloud writes to preserve revision order.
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
  bool get hasSyncError =>
      _syncStatus == SyncStatus.failed || _syncStatus == SyncStatus.conflict;
  bool get hasSyncConflict => _syncStatus == SyncStatus.conflict;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadProject() async {
    _isLoading = true;
    _syncStatus = SyncStatus.loading;
    _error = null;
    _notify();

    try {
      _projects = await _repository.loadProjects();

      if (_selectedProjectId != null &&
          !_projects.any((item) => item.id == _selectedProjectId)) {
        _selectedProjectId = null;
      }

      if (_repository.hasSyncConflict) {
        _syncStatus = SyncStatus.conflict;
        _error =
            'Your local changes conflict with a newer cloud version. '
            'Your local recovery data has been preserved. '
            'Resolve the conflict before saving again.';
      } else if (_repository.lastSyncError != null) {
        _syncStatus = SyncStatus.failed;
        _error = 'Cloud synchronization failed: ${_repository.lastSyncError}';
      } else {
        _syncStatus = SyncStatus.saved;
        _error = null;
      }
    } catch (exception) {
      _syncStatus = SyncStatus.failed;
      _error = 'Could not load projects: $exception';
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

  void showWorkspace() {
    _selectedProjectId = null;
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
      _selectedProjectId = null;
    }

    _notify();
    await _saveProjects();
  }

  Future<void> addMilestone(Milestone milestone) async {
    final current = project;
    if (current == null) return;

    await updateProject(
      current.copyWith(milestones: [...current.milestones, milestone]),
    );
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
    // A revision conflict must not be retried as an ordinary network error.
    if (_repository.hasSyncConflict) {
      _syncStatus = SyncStatus.conflict;
      _error =
          'Cloud changes conflict with your local data. '
          'Resolve the conflict before saving.';
      _notify();
      return;
    }

    final snapshot = List<Project>.unmodifiable(_projects);

    _syncStatus = SyncStatus.saving;
    _error = null;
    _notify();

    // Read the revision when this operation reaches the front of the queue.
    // This ensures each successful save uses the revision returned by
    // the preceding save.
    final operation = _saveQueue.then((_) async {
      await _repository.saveProjects(
        snapshot,
        expectedRevision: _repository.cloudRevision,
      );
    });

    // A failed operation must not permanently break the queue.
    _saveQueue = operation.catchError((Object exception) {});

    try {
      await operation;

      // Do not mark the application saved if newer edits were made
      // while this snapshot was being uploaded.
      if (listEquals(snapshot, _projects)) {
        _syncStatus = SyncStatus.saved;
        _error = null;
      }
    } catch (exception) {
      if (_repository.hasSyncConflict ||
          exception.toString().contains('SYNC_CONFLICT')) {
        _syncStatus = SyncStatus.conflict;
        _error =
            'Another cloud version has been saved. '
            'Your local changes are preserved, but automatic saving '
            'has stopped until the conflict is resolved.';
      } else {
        _syncStatus = SyncStatus.failed;
        _error = 'Could not save projects: $exception';
      }
    }

    _notify();
  }

  // Retry is appropriate for temporary failures, not revision conflicts.
  Future<void> retrySync() async {
    if (_repository.hasSyncConflict) {
      _syncStatus = SyncStatus.conflict;
      _error = 'Resolve the cloud conflict before retrying.';
      _notify();
      return;
    }

    await _saveProjects();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
