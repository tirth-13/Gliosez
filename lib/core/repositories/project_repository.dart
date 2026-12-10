import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/milestone.dart';
import '../models/project.dart';
import '../models/project_task.dart';

class ProjectRepository {
  static const String _storageKey = 'gliosez_project';

  Future<Project> loadProject() async {
    final preferences = await SharedPreferences.getInstance();
    final savedData = preferences.getString(_storageKey);

    if (savedData != null) {
      final json = jsonDecode(savedData) as Map<String, dynamic>;
      return Project.fromJson(json);
    }

    final project = _createInitialProject();
    await saveProject(project);
    return project;
  }

  Future<void> saveProject(Project project) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_storageKey, jsonEncode(project.toJson()));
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
