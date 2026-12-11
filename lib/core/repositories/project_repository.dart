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

  final SupabaseClient _client = Supabase.instance.client;

  // Load projects from Supabase.
  // If the cloud is empty, migrate the existing local projects.

  Future<List<Project>> loadProjects() async {
    // Retrieve projects and their nested milestones and tasks.
    final cloudProjects = await _client.from('projects').select('''
    id,
    name,
    description,
    position,
    milestones (
      id,
      title,
      description,
      position,
      tasks (
        id,
        title,
        description,
        status,
        position
      )
    )
  ''');

    // Convert the database response into editable Dart maps.
    final orderedProjects = cloudProjects.map((row) {
      return Map<String, dynamic>.from(row);
    }).toList();

    // Sort projects by their saved positions.
    orderedProjects.sort((a, b) {
      final aPosition = (a['position'] as num?)?.toInt() ?? 0;
      final bPosition = (b['position'] as num?)?.toInt() ?? 0;

      return aPosition.compareTo(bPosition);
    });

    // Sort milestones and tasks inside every project.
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

    // Convert the sorted database data into application models.
    return orderedProjects.map((row) {
      return Project.fromJson(row);
    }).toList();
  }

  // Save the complete project hierarchy through our SQL function.
  Future<void> saveProjects(List<Project> projects) async {
    final projectData = projects.map((project) {
      return project.toJson();
    }).toList();

    await _client.rpc('save_projects', params: {'p_projects': projectData});
  }

  // Read existing local data for the one-time cloud migration.
  Future<List<Project>> _loadLocalProjects() async {
    final preferences = await SharedPreferences.getInstance();

    final savedData = preferences.getString(_storageKey);

    // First installation: create the initial Gliosez project.
    if (savedData == null) {
      return [_createInitialProject()];
    }

    final decoded = jsonDecode(savedData);

    // Current format: a list of projects.
    if (decoded is List) {
      return decoded.map((item) {
        return Project.fromJson(Map<String, dynamic>.from(item as Map));
      }).toList();
    }

    // Older format: a single project object.
    if (decoded is Map) {
      return [Project.fromJson(Map<String, dynamic>.from(decoded))];
    }

    throw const FormatException(
      'Saved project data has an unsupported format.',
    );
  }

  // Generate new UUIDs while preserving the nested relationships.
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
          );
        }).toList();

        return Milestone(
          id: uuid.v4(),
          title: milestone.title,
          description: milestone.description,
          tasks: newTasks,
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
              title: 'Integrate local storage',
              description: 'Store project information on the device.',
            ),
            ProjectTask(
              id: 'persistence-2',
              title: 'Implement JSON serialization',
              description: 'Convert project data to and from JSON.',
            ),
            ProjectTask(
              id: 'persistence-3',
              title: 'Verify data restoration',
              description: 'Restore saved progress after restarting the app.',
            ),
          ],
        ),
      ],
    );
  }
}
