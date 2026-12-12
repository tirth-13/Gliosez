import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/milestone.dart';

class MilestoneEditorDialog extends StatefulWidget {
  final Milestone? milestone;

  const MilestoneEditorDialog({super.key, this.milestone});

  @override
  State<MilestoneEditorDialog> createState() => _MilestoneEditorDialogState();
}

class _MilestoneEditorDialogState extends State<MilestoneEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  DateTime? _startDate;
  DateTime? _targetDate;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.milestone?.title ?? '',
    );

    _descriptionController = TextEditingController(
      text: widget.milestone?.description ?? '',
    );

    _startDate = widget.milestone?.startDate;
    _targetDate = widget.milestone?.targetDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _selectDate({required bool isStartDate}) async {
    final currentDate = isStartDate ? _startDate : _targetDate;

    final initialDate =
        currentDate ??
        (isStartDate
            ? DateUtils.dateOnly(DateTime.now())
            : _startDate ?? DateUtils.dateOnly(DateTime.now()));

    final firstDate = isStartDate
        ? DateTime(2000)
        : _startDate ?? DateTime(2000);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(2100),
      helpText: isStartDate ? 'Select start date' : 'Select target date',
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isStartDate) {
        _startDate = DateUtils.dateOnly(picked);

        if (_targetDate != null && _targetDate!.isBefore(_startDate!)) {
          _targetDate = null;
        }
      } else {
        _targetDate = DateUtils.dateOnly(picked);
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate != null &&
        _targetDate != null &&
        _targetDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Target date cannot be before the start date.'),
        ),
      );
      return;
    }

    final milestone = Milestone(
      id: widget.milestone?.id ?? Uuid().v4(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      tasks: widget.milestone?.tasks ?? const [],
      startDate: _startDate,
      targetDate: _targetDate,
    );

    Navigator.of(context).pop(milestone);
  }

  Widget _dateSelector({
    required String label,
    required DateTime? date,
    required VoidCallback onSelect,
    required VoidCallback onClear,
  }) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onSelect,
            icon: const Icon(Icons.calendar_today),
            label: Text(
              date == null ? label : '$label: ${_formatDate(date)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (date != null)
          IconButton(
            tooltip: 'Clear date',
            onPressed: onClear,
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.milestone != null;

    return AlertDialog(
      title: Text(editing ? 'Edit milestone' : 'Create milestone'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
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
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Milestone schedule',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 10),
                _dateSelector(
                  label: 'Start date',
                  date: _startDate,
                  onSelect: () => _selectDate(isStartDate: true),
                  onClear: () => setState(() => _startDate = null),
                ),
                const SizedBox(height: 10),
                _dateSelector(
                  label: 'Target date',
                  date: _targetDate,
                  onSelect: () => _selectDate(isStartDate: false),
                  onClear: () => setState(() => _targetDate = null),
                ),
                const SizedBox(height: 8),
                Text(
                  'Both dates are optional. Set either or both to schedule this milestone.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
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
