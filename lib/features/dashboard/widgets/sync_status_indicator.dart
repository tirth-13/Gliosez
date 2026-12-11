import 'package:material_ui/material_ui.dart';

import '../providers/project_controller.dart';

class SyncStatusIndicator extends StatelessWidget {
  final ProjectController controller;

  const SyncStatusIndicator({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        switch (controller.syncStatus) {
          case SyncStatus.loading:
            return const _StatusDisplay(
              icon: Icons.cloud_download_outlined,
              label: 'Loading',
            );

          case SyncStatus.saving:
            return const _StatusDisplay(
              icon: Icons.cloud_upload_outlined,
              label: 'Saving...',
              showProgress: true,
            );

          case SyncStatus.saved:
            return const _StatusDisplay(
              icon: Icons.cloud_done_outlined,
              label: 'Saved',
            );

          case SyncStatus.failed:
            return Tooltip(
              message: controller.error ?? 'Synchronization failed',
              child: TextButton.icon(
                onPressed: controller.retrySync,
                icon: const Icon(Icons.cloud_off_outlined),
                label: const Text('Retry'),
              ),
            );

          case SyncStatus.conflict:
            return Tooltip(
              message: controller.error ?? 'Cloud synchronization conflict',
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18),
                  SizedBox(width: 7),
                  Text('Conflict'),
                ],
              ),
            );
        }
      },
    );
  }
}

class _StatusDisplay extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool showProgress;

  const _StatusDisplay({
    required this.icon,
    required this.label,
    this.showProgress = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showProgress)
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          Icon(icon, size: 18),
        const SizedBox(width: 7),
        Text(label),
      ],
    );
  }
}
