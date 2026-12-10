
import 'package:material_ui/material_ui.dart';

import '../../../core/models/milestone.dart';

class MilestoneEditorDialog extends StatefulWidget {
  final Milestone? milestone;

  const MilestoneEditorDialog({
    super.key,
    this.milestone,
  });

  @override
  State<MilestoneEditorDialog> createState() =>
      _MilestoneEditorDialogState();
}

class _MilestoneEditorDialogState
    extends State<MilestoneEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.milestone?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: widget.milestone?.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final milestone = Milestone(
      id: widget.milestone?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      tasks: widget.milestone?.tasks ?? const [],
    );

    Navigator.of(context).pop(milestone);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.milestone != null;

    return AlertDialog(
      title: Text(editing ? 'Edit milestone' : 'Create milestone'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Milestone title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a milestone title.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(editing ? 'Save changes' : 'Create milestone'),
        ),
      ],
    );
  }
}
