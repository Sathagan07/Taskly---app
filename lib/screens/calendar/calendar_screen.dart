import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme/app_theme.dart';
import '../../models/task_model.dart';
import '../../services/firestore_service.dart';
import '../tasks/add_task_sheet.dart';
import '../tasks/edit_task_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;
  bool _dailyAgendaOnly = false;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final firestore = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule & Calendar',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'month', label: Text('M')),
              ButtonSegment(value: 'week', label: Text('W')),
              ButtonSegment(value: 'day', label: Text('D')),
            ],
            selected: {
              _dailyAgendaOnly
                  ? 'day'
                  : (_calendarFormat == CalendarFormat.week ? 'week' : 'month')
            },
            onSelectionChanged: (sel) {
              final choice = sel.first;
              setState(() {
                if (choice == 'day') {
                  _dailyAgendaOnly = true;
                } else if (choice == 'week') {
                  _dailyAgendaOnly = false;
                  _calendarFormat = CalendarFormat.week;
                } else {
                  _dailyAgendaOnly = false;
                  _calendarFormat = CalendarFormat.month;
                }
              });
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: StreamBuilder<List<TaskModel>>(
        stream: firestore.streamTasks(),
        builder: (context, snapshot) {
          final allTasks = snapshot.data ?? [];
          final dayTasks = allTasks
              .where((t) => _isSameDay(t.dueDateTime, _selectedDay))
              .toList()
            ..sort((a, b) => a.dueDateTime.compareTo(b.dueDateTime));

          return Column(
            children: [
              if (!_dailyAgendaOnly)
                TableCalendar<TaskModel>(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2035, 12, 31),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) => _isSameDay(day, _selectedDay),
                  eventLoader: (day) => allTasks
                      .where((t) => _isSameDay(t.dueDateTime, day))
                      .toList(),
                  onDaySelected: (selected, focused) {
                    setState(() {
                      _selectedDay = selected;
                      _focusedDay = focused;
                    });
                  },
                  onFormatChanged: (fmt) =>
                      setState(() => _calendarFormat = fmt),
                  calendarStyle: CalendarStyle(
                    selectedDecoration: const BoxDecoration(
                      color: AppColors.primaryPurple,
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: AppColors.secondaryBlue.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: AppColors.secondaryBlue,
                      shape: BoxShape.circle,
                    ),
                  ),
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('EEEE, MMM d, y').format(_selectedDay),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add for Day'),
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        builder: (_) =>
                            AddTaskSheet(initialDate: _selectedDay),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: dayTasks.isEmpty
                    ? const Center(
                        child: Text('No tasks scheduled for this date.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: dayTasks.length,
                        itemBuilder: (context, index) {
                          final task = dayTasks[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        EditTaskScreen(task: task)),
                              ),
                              leading: Checkbox(
                                value: task.isCompleted,
                                activeColor: AppColors.primaryPurple,
                                onChanged: (val) =>
                                    firestore.toggleTaskCompletion(
                                        task, val ?? false),
                              ),
                              title: Text(
                                task.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${DateFormat('h:mm a').format(task.dueDateTime)} • ${task.category}',
                              ),
                              trailing: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: task.priority.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
