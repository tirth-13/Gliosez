import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/milestone.dart';
import '../models/project.dart';
import '../models/project_task.dart';

class ProjectRepository {
  static const String _storageKey = 'gliosez_project';
  static const String _migrationKey = 'gliosez_cloud_migration_completed';
  static const String _pendingSyncKey = 'gliosez_pending_cloud_sync';

  final SupabaseClient _client = Supabase.instance.client;

  int _cloudRevision = 0;
  bool _hasSyncConflict = false;
  String? _lastSyncError;

  int get cloudRevision => _cloudRevision;
  bool get hasSyncConflict => _hasSyncConflict;
  String? get lastSyncError => _lastSyncError;

  bool _isConflict(Object exception) {
    if (exception is PostgrestException) {
      return exception.code == '40001' ||
          exception.message.contains('SYNC_CONFLICT');
    }

    return exception.toString().contains('SYNC_CONFLICT');
  }

  Future<void> _loadCloudRevision() async {
    final state = await _client
        .from('project_sync_state')
        .select('revision')
        .maybeSingle();

    _cloudRevision = (state?['revision'] as num?)?.toInt() ?? 0;
  }

  Future<int> _uploadProjects(
    List<Project> projects,
    int expectedRevision,
  ) async {
    final projectData = projects.map((project) {
      return project.toJson();
    }).toList();

    final result = await _client.rpc(
      'save_projects',
      params: {
        'p_projects': projectData,
        'p_expected_revision': expectedRevision,
      },
    );

    if (result is! num) {
      throw const FormatException(
        'The cloud save function returned an invalid revision.',
      );
    }

    return result.toInt();
  }

  Future<void> saveProjects(
    List<Project> projects, {
    required int expectedRevision,
  }) async {
    if (_hasSyncConflict) {
      throw Exception(
        'A synchronization conflict needs to be resolved before saving.',
      );
    }

    final preferences = await SharedPreferences.getInstance();

    // Capture the complete project snapshot and its base revision.
    final snapshot = projects.map((project) {
      return project.toJson();
    }).toList();

    final pendingData = jsonEncode({
      'expectedRevision': expectedRevision,
      'projects': snapshot,
    });

    // Persist locally before attempting the cloud operation.
    final stored = await preferences.setString(_pendingSyncKey, pendingData);

    if (!stored) {
      throw Exception(
        'Could not save pending changes to local recovery storage.',
      );
    }

    try {
      final newRevision = await _uploadProjects(projects, expectedRevision);

      _cloudRevision = newRevision;

      await preferences.remove(_pendingSyncKey);

      _lastSyncError = null;
      _hasSyncConflict = false;
    } catch (exception) {
      _lastSyncError = exception.toString();
      _hasSyncConflict = _isConflict(exception);
      rethrow;
    }
  }

  Future<List<Project>> loadProjects() async {
    final preferences = await SharedPreferences.getInstance();

    // A pending snapshot takes priority over older cloud data.
    final pendingSnapshot = preferences.getString(_pendingSyncKey);

    if (pendingSnapshot != null) {
      final decoded = jsonDecode(pendingSnapshot);

      // Current pending format contains both revision and projects.
      if (decoded is Map) {
        final pending = Map<String, dynamic>.from(decoded);

        final expectedRevision = (pending['expectedRevision'] as num).toInt();

        final projectData = pending['projects'] as List<dynamic>;

        final recoveredProjects = projectData.map((item) {
          return Project.fromJson(Map<String, dynamic>.from(item as Map));
        }).toList();

        try {
          final newRevision = await _uploadProjects(
            recoveredProjects,
            expectedRevision,
          );

          _cloudRevision = newRevision;

          await preferences.remove(_pendingSyncKey);

          _lastSyncError = null;
          _hasSyncConflict = false;
        } catch (exception) {
          _lastSyncError = exception.toString();
          _hasSyncConflict = _isConflict(exception);
        }

        // Never replace a pending local snapshot with older cloud data.
        return recoveredProjects;
      }

      // Older Milestone 20 snapshots did not record their base revision.
      // They cannot safely be uploaded automatically.
      if (decoded is List) {
        _hasSyncConflict = true;
        _lastSyncError =
            'An older pending snapshot has no recorded cloud revision. '
            'It needs conflict review before synchronization.';

        return decoded.map((item) {
          return Project.fromJson(Map<String, dynamic>.from(item as Map));
        }).toList();
      }

      throw const FormatException(
        'The pending project snapshot has an unsupported format.',
      );
    }

    _lastSyncError = null;
    _hasSyncConflict = false;

    await _loadCloudRevision();

    // No pending changes: load the authoritative cloud snapshot.
    final cloudProjects = await _client.from('projects').select('''
      id,
      name,
      description,
      position,
      
      milestones (
        id,
        title,
        description,
        start_date,
        target_date,
        position,
        
        tasks (
          id,
          title,
          description,
          status,
          priority,
          due_date,
          position
        )

      )
    ''');

    final orderedProjects = cloudProjects.map((row) {
      return Map<String, dynamic>.from(row);
    }).toList();

    orderedProjects.sort((a, b) {
      final aPosition = (a['position'] as num?)?.toInt() ?? 0;
      final bPosition = (b['position'] as num?)?.toInt() ?? 0;
      return aPosition.compareTo(bPosition);
    });

    for (final project in orderedProjects) {
      final milestones = (project['milestones'] as List<dynamic>? ?? []).map((
        item,
      ) {
        return Map<String, dynamic>.from(item as Map);
      }).toList();

      milestones.sort((a, b) {
        final aPosition = (a['position'] as num?)?.toInt() ?? 0;
        final bPosition = (b['position'] as num?)?.toInt() ?? 0;
        return aPosition.compareTo(bPosition);
      });

      for (final milestone in milestones) {
        final tasks = (milestone['tasks'] as List<dynamic>? ?? []).map((item) {
          return Map<String, dynamic>.from(item as Map);
        }).toList();

        tasks.sort((a, b) {
          final aPosition = (a['position'] as num?)?.toInt() ?? 0;
          final bPosition = (b['position'] as num?)?.toInt() ?? 0;
          return aPosition.compareTo(bPosition);
        });

        milestone['tasks'] = tasks;
      }

      project['milestones'] = milestones;
    }

    if (orderedProjects.isNotEmpty) {
      // Existing cloud data is authoritative.
      await preferences.setBool(_migrationKey, true);

      return orderedProjects.map((row) {
        return Project.fromJson(row);
      }).toList();
    }

    // Cloud is empty. Perform the one-time legacy local migration.
    final migrationCompleted = preferences.getBool(_migrationKey) ?? false;

    if (migrationCompleted) {
      return [];
    }

    final localProjects = _convertIdsToUuids(await _loadLocalProjects());

    try {
      final newRevision = await _uploadProjects(localProjects, _cloudRevision);

      _cloudRevision = newRevision;

      await preferences.setBool(_migrationKey, true);
      _lastSyncError = null;
      _hasSyncConflict = false;
    } catch (exception) {
      // Keep the converted projects visible. saveProjects/_uploadProjects
      // are not used here because migration has its own recovery path.
      _lastSyncError = exception.toString();
      _hasSyncConflict = _isConflict(exception);

      // Store the converted IDs and their base revision so the next
      // launch can recover the exact same migration snapshot.
      await preferences.setString(
        _pendingSyncKey,
        jsonEncode({
          'expectedRevision': _cloudRevision,
          'projects': localProjects.map((project) {
            return project.toJson();
          }).toList(),
        }),
      );
    }

    return localProjects;
  }

  Future<List<Project>> _loadLocalProjects() async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(_storageKey);

    if (savedData == null) {
      return [_createInitialProject()];
    }

    final decoded = jsonDecode(savedData);

    if (decoded is List) {
      return decoded.map((item) {
        return Project.fromJson(Map<String, dynamic>.from(item as Map));
      }).toList();
    }

    if (decoded is Map) {
      return [Project.fromJson(Map<String, dynamic>.from(decoded))];
    }

    throw const FormatException(
      'Saved project data has an unsupported format.',
    );
  }

  List<Project> _convertIdsToUuids(List<Project> projects) {
    const uuid = Uuid();

    return projects.map((project) {
      final newMilestones = project.milestones.map((milestone) {
        final newTasks = milestone.tasks.map((task) {
          return ProjectTask(
            id: uuid.v4(),
            title: task.title,
            description: task.description,
            status: task.status,
            priority: task.priority,
            dueDate: task.dueDate,
          );
        }).toList();

        return Milestone(
          id: uuid.v4(),
          title: milestone.title,
          description: milestone.description,
          tasks: newTasks,
          startDate: milestone.startDate,
          targetDate: milestone.targetDate,
        );
      }).toList();

      return Project(
        id: uuid.v4(),
        name: project.name,
        description: project.description,
        milestones: newMilestones,
      );
    }).toList();
  }

  Project _createInitialProject() {
    return const Project(
      id: 'gliosez',
      name: 'Gliosez',
      description: 'A long-term software development and learning project.',
      milestones: [
        Milestone(
          id: 'foundation',
          title: 'Application foundation',
          description: 'Set up the Flutter application and development tools.',
          tasks: [
            ProjectTask(
              id: 'foundation-1',
              title: 'Create Flutter project',
              description: 'Initialize the Android application.',
              status: TaskStatus.completed,
            ),
            ProjectTask(
              id: 'foundation-2',
              title: 'Establish application architecture',
              description:
                  'Create the initial folder structure and app entry point.',
              status: TaskStatus.completed,
            ),
            ProjectTask(
              id: 'foundation-3',
              title: 'Build dashboard interface',
              description: 'Create the initial dashboard and reusable widgets.',
              status: TaskStatus.completed,
            ),
            ProjectTask(
              id: 'foundation-4',
              title: 'Configure automated widget tests',
              description: 'Verify that the dashboard renders correctly.',
              status: TaskStatus.completed,
            ),
          ],
        ),
        Milestone(
          id: 'project-management',
          title: 'Project management engine',
          description: 'Build project, milestone and task tracking.',
          tasks: [
            ProjectTask(
              id: 'management-1',
              title: 'Create project data models',
              description: 'Represent projects, milestones and tasks in Dart.',
              status: TaskStatus.completed,
            ),
            ProjectTask(
              id: 'management-2',
              title: 'Implement project repository',
              description: 'Load and save project data.',
            ),
            ProjectTask(
              id: 'management-3',
              title: 'Implement application state management',
              description: 'Connect project data to the UI.',
            ),
            ProjectTask(
              id: 'management-4',
              title: 'Display dynamic project progress',
              description: 'Calculate progress from completed tasks.',
            ),
            ProjectTask(
              id: 'management-5',
              title: 'Add interactive task completion',
              description: 'Allow tasks to be marked complete or pending.',
            ),
          ],
        ),
        Milestone(
          id: 'persistence',
          title: 'Data persistence',
          description: 'Make project progress survive application restarts.',
          tasks: [
            ProjectTask(
              id: 'persistence-1',
              title: 'Implement JSON serialization',
              description: 'Convert project data to and from JSON.',
            ),
            ProjectTask(
              id: 'persistence-2',
              title: 'Verify data restoration',
              description: 'Restore saved progress after restarting the app.',
            ),
          ],
        ),
      ],
    );
  }
}
