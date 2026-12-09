import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/category_model.dart';
import '../../models/task_model.dart';
import '../../services/firestore_service.dart';

class EditTaskScreen extends StatefulWidget {
  final TaskModel task;
  const EditTaskScreen({super.key, required this.task});

  @override
  State<EditTaskScreen> createState() => _EditTaskScreenState();
}

class _EditTaskScreenState extends State<EditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late TaskPriority _priority;
  late String _selectedCategory;
  late String _recurrence;
  late int _customIntervalDays;
  late bool _enableReminder;
  late bool _isCompleted;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task.title);
    _descCtrl = TextEditingController(text: widget.task.description);
    _selectedDate = widget.task.dueDateTime;
    _selectedTime = TimeOfDay.fromDateTime(widget.task.dueDateTime);
    _priority = widget.task.priority;
    _selectedCategory = widget.task.category;
    _recurrence = widget.task.recurrence;
    _customIntervalDays = widget.task.customIntervalDays;
    _enableReminder = widget.task.reminderAt != null;
    _isCompleted = widget.task.isCompleted;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _updateTask() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final dueDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final updated = widget.task.copyWith(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      dueDateTime: dueDateTime,
      priority: _priority,
      category: _selectedCategory,
      reminderAt: _enableReminder ? dueDateTime : null,
      clearReminder: !_enableReminder,
      recurrence: _recurrence,
      customIntervalDays: _customIntervalDays,
      isCompleted: _isCompleted,
    );

    try {
      await context.read<FirestoreService>().updateTask(updated);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteTask() async {
    await context.read<FirestoreService>().deleteTask(widget.task.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final firestore = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Task'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            tooltip: 'Delete Task',
            onPressed: _deleteTask,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Task Title *'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Task title is required'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 18),
              const Text('Priority',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: TaskPriority.values.map((p) {
                  final selected = _priority == p;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Center(child: Text(p.label)),
                        selected: selected,
                        selectedColor: p.color.withValues(alpha: 0.2),
                        labelStyle: TextStyle(
                          color: selected ? p.color : null,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _priority = p),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              const Text('Category',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              StreamBuilder<List<CategoryModel>>(
                stream: firestore.streamCategories(),
                builder: (context, snapshot) {
                  final categories =
                      snapshot.data ?? CategoryModel.defaultCategories();
                  return Wrap(
                    spacing: 8,
                    children: categories.map((cat) {
                      return ChoiceChip(
                        avatar: Icon(cat.icon, size: 16, color: cat.color),
                        label: Text(cat.name),
                        selected: _selectedCategory == cat.name,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat.name),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(DateFormat('MMM d, y').format(_selectedDate)),
                      onPressed: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 18),
                      label: Text(_selectedTime.format(context)),
                      onPressed: _pickTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _recurrence,
                decoration: const InputDecoration(
                  labelText: 'Repeat Schedule',
                  prefixIcon: Icon(Icons.repeat_rounded),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'none', child: Text('Does not repeat')),
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  DropdownMenuItem(
                      value: 'custom', child: Text('Custom (Every N days)')),
                ],
                onChanged: (v) => setState(() => _recurrence = v ?? 'none'),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Push Reminder Alert'),
                value: _enableReminder,
                onChanged: (v) => setState(() => _enableReminder = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mark as Completed'),
                value: _isCompleted,
                onChanged: (v) => setState(() => _isCompleted = v),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _saving ? null : _updateTask,
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Save Changes',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
