import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/category_model.dart';
import '../../models/task_model.dart';
import '../../services/firestore_service.dart';
import '../categories/categories_screen.dart';
import 'edit_task_screen.dart';

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  String _searchQuery = '';
  String _statusFilter = 'All';
  TaskPriority? _priorityFilter;
  String _categoryFilter = 'All';
  String _sortBy = 'dueDate';

  @override
  Widget build(BuildContext context) {
    final firestore = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'Manage Categories',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CategoriesScreen()),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort Tasks',
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'dueDate', child: Text('Sort by Due Date')),
              PopupMenuItem(
                  value: 'priority', child: Text('Sort by Priority (High first)')),
              PopupMenuItem(
                  value: 'created', child: Text('Sort by Newest Created')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search tasks by title or description...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ...['All', 'Pending', 'Completed', 'Overdue'].map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(status),
                      selected: _statusFilter == status,
                      onSelected: (_) => setState(() => _statusFilter = status),
                    ),
                  );
                }),
                const SizedBox(width: 6),
                ...TaskPriority.values.map((p) {
                  final selected = _priorityFilter == p;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('${p.label} Priority'),
                      selected: selected,
                      selectedColor: p.color.withValues(alpha: 0.2),
                      onSelected: (_) => setState(
                          () => _priorityFilter = selected ? null : p),
                    ),
                  );
                }),
              ],
            ),
          ),
          StreamBuilder<List<CategoryModel>>(
            stream: firestore.streamCategories(),
            builder: (context, catSnap) {
              final categories =
                  catSnap.data ?? CategoryModel.defaultCategories();
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All Categories'),
                        selected: _categoryFilter == 'All',
                        onSelected: (_) =>
                            setState(() => _categoryFilter = 'All'),
                      ),
                    ),
                    ...categories.map((c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.name),
                            selected: _categoryFilter == c.name,
                            onSelected: (_) =>
                                setState(() => _categoryFilter = c.name),
                          ),
                        )),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<List<TaskModel>>(
              stream: firestore.streamTasks(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var tasks = List<TaskModel>.from(snapshot.data ?? []);

                if (_searchQuery.isNotEmpty) {
                  tasks = tasks
                      .where((t) =>
                          t.title.toLowerCase().contains(_searchQuery) ||
                          t.description.toLowerCase().contains(_searchQuery))
                      .toList();
                }

                if (_statusFilter == 'Pending') {
                  tasks = tasks.where((t) => !t.isCompleted).toList();
                } else if (_statusFilter == 'Completed') {
                  tasks = tasks.where((t) => t.isCompleted).toList();
                } else if (_statusFilter == 'Overdue') {
                  tasks = tasks.where((t) => t.isOverdue).toList();
                }

                if (_priorityFilter != null) {
                  tasks = tasks
                      .where((t) => t.priority == _priorityFilter)
                      .toList();
                }

                if (_categoryFilter != 'All') {
                  tasks = tasks
                      .where((t) => t.category == _categoryFilter)
                      .toList();
                }

                if (_sortBy == 'priority') {
                  tasks.sort(
                      (a, b) => b.priority.rank.compareTo(a.priority.rank));
                } else if (_sortBy == 'created') {
                  tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                } else {
                  tasks.sort((a, b) => a.dueDateTime.compareTo(b.dueDateTime));
                }

                if (tasks.isEmpty) {
                  return const Center(
                    child: Text(
                      'No matching tasks found.',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return Dismissible(
                      key: ValueKey(task.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.delete_rounded,
                            color: Colors.white),
                      ),
                      onDismissed: (_) => firestore.deleteTask(task.id),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => EditTaskScreen(task: task)),
                          ),
                          leading: Checkbox(
                            value: task.isCompleted,
                            activeColor: AppColors.primaryPurple,
                            onChanged: (val) => firestore.toggleTaskCompletion(
                                task, val ?? false),
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (task.description.isNotEmpty)
                                Text(
                                  task.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: 2),
                              Text(
                                '${task.category} • ${DateFormat('MMM d, h:mm a').format(task.dueDateTime)}${task.recurrence != 'none' ? ' • ↻ ${task.recurrence}' : ''}',
                                style: TextStyle(
                                  color: task.isOverdue ? Colors.red : null,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: task.priority.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              task.priority.label,
                              style: TextStyle(
                                color: task.priority.color,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
