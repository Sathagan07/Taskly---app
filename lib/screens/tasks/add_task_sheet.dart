import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/theme/app_theme.dart';
import '../../models/category_model.dart';
import '../../models/task_model.dart';
import '../../services/firestore_service.dart';
import '../../services/voice_parser_service.dart';

class AddTaskSheet extends StatefulWidget {
  final DateTime? initialDate;
  final bool startListening;

  const AddTaskSheet({
    super.key,
    this.initialDate,
    this.startListening = false,
  });

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  late DateTime _selectedDate;
  TimeOfDay _selectedTime = TimeOfDay.now();
  TaskPriority _priority = TaskPriority.medium;
  String _selectedCategory = 'Personal';
  String _recurrence = 'none';
  int _customIntervalDays = 2;
  bool _enableReminder = true;
  bool _saving = false;
  bool _isListening = false;
  String _spokenWords = '';

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    if (widget.startListening) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toggleVoiceInput());
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );

    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Speech recognition unavailable on this device.')),
        );
      }
      return;
    }

    setState(() {
      _isListening = true;
      _spokenWords = '';
    });

    await _speech.listen(
      onResult: (result) {
        setState(() {
          _spokenWords = result.recognizedWords;
        });
        if (result.finalResult && _spokenWords.isNotEmpty) {
          final parsed = VoiceParserService.parseCommand(_spokenWords);
          setState(() {
            _titleCtrl.text = parsed.title;
            _selectedDate = parsed.dueDateTime;
            _selectedTime = TimeOfDay.fromDateTime(parsed.dueDateTime);
            _priority = parsed.priority;
            _selectedCategory = parsed.category;
            _isListening = false;
          });
        }
      },
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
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

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final dueDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final task = TaskModel(
      id: '',
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      dueDateTime: dueDateTime,
      priority: _priority,
      category: _selectedCategory,
      reminderAt: _enableReminder ? dueDateTime : null,
      recurrence: _recurrence,
      customIntervalDays: _customIntervalDays,
      createdAt: DateTime.now(),
    );

    try {
      await context.read<FirestoreService>().addTask(task);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving task: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = context.read<FirestoreService>();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add New Task',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          backgroundColor: _isListening
                              ? Colors.red.withValues(alpha: 0.15)
                              : AppColors.primaryPurple.withValues(alpha: 0.12),
                        ),
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none_rounded,
                          color: _isListening
                              ? Colors.red
                              : AppColors.primaryPurple,
                        ),
                        tooltip: 'Voice Input',
                        onPressed: _toggleVoiceInput,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
              if (_isListening || _spokenWords.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _isListening
                        ? (_spokenWords.isEmpty
                            ? 'Listening... Try: "Remind me to complete my project tomorrow at 10 AM"'
                            : 'Heard: "$_spokenWords"')
                        : 'Parsed from voice: "$_spokenWords"',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Task Title *',
                  hintText: 'e.g., Complete project report',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Task title is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                ),
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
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
                      final isSelected = _selectedCategory == cat.name;
                      return ChoiceChip(
                        avatar: Icon(cat.icon, size: 16, color: cat.color),
                        label: Text(cat.name),
                        selected: isSelected,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat.name),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _recurrence,
                      decoration: const InputDecoration(
                        labelText: 'Repeat Schedule',
                        prefixIcon: Icon(Icons.repeat_rounded),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'none', child: Text('Does not repeat')),
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(
                            value: 'weekly', child: Text('Weekly')),
                        DropdownMenuItem(
                            value: 'monthly', child: Text('Monthly')),
                        DropdownMenuItem(
                            value: 'custom', child: Text('Custom (Every N days)')),
                      ],
                      onChanged: (v) =>
                          setState(() => _recurrence = v ?? 'none'),
                    ),
                  ),
                  if (_recurrence == 'custom') ...[
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        initialValue: '$_customIntervalDays',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Days'),
                        onChanged: (v) => _customIntervalDays =
                            int.tryParse(v)?.clamp(1, 365) ?? 2,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Push Reminder Alert'),
                subtitle: const Text('Notify at scheduled due time'),
                value: _enableReminder,
                onChanged: (v) => setState(() => _enableReminder = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _saving ? null : _saveTask,
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Save Task',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
