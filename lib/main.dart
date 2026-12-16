import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TaskManagerApp());
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.completed = false,
  });

  final String id;
  String title;
  String notes;
  bool completed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'completed': completed,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        title: json['title'] as String,
        notes: (json['notes'] as String?) ?? '',
        completed: (json['completed'] as bool?) ?? false,
      );
}

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key});

  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  ThemeMode _theme = ThemeMode.system;

  void _changeTheme(bool dark) {
    setState(() => _theme = dark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      themeMode: _theme,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: TaskHomePage(
        isDark: _theme == ThemeMode.dark,
        onThemeChanged: _changeTheme,
      ),
    );
  }
}

enum TaskFilter { all, active, completed }

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  static const _storageKey = 'demoapp_tasks_v1';
  final List<Task> _tasks = [];
  TaskFilter _filter = TaskFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _tasks
          ..clear()
          ..addAll(decoded.map(
            (entry) => Task.fromJson(entry as Map<String, dynamic>),
          ));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load saved tasks: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = jsonEncode(_tasks.map((t) => t.toJson()).toList());
      final saved = await prefs.setString(_storageKey, data);
      if (!saved) throw StateError('Storage rejected the update');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save tasks: $error')),
        );
      }
    }
  }

  Future<void> _editTask({Task? existing}) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');

    final result = await showDialog<({String title, String notes})>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'New task' : 'Edit task'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Task title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isEmpty) return;
              Navigator.pop(dialogContext, (
                title: title,
                notes: notesController.text.trim(),
              ));
            },
            child: Text(existing == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );

    titleController.dispose();
    notesController.dispose();

    if (!mounted || result == null) return;
    setState(() {
      if (existing != null) {
        existing.title = result.title;
        existing.notes = result.notes;
      } else {
        _tasks.insert(
          0,
          Task(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: result.title,
            notes: result.notes,
          ),
        );
      }
    });
    await _saveTasks();
  }

  void _toggleTask(Task task, bool? value) {
    setState(() => task.completed = value ?? false);
    _saveTasks();
  }

  Future<void> _deleteTask(Task task) async {
    final index = _tasks.indexOf(task);
    setState(() => _tasks.remove(task));
    await _saveTasks();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Task deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() => _tasks.insert(index.clamp(0, _tasks.length).toInt(), task));
            _saveTasks();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _tasks.where((task) => task.completed).length;
    final visible = _tasks.where((task) {
      return switch (_filter) {
        TaskFilter.all => true,
        TaskFilter.active => !task.completed,
        TaskFilter.completed => task.completed,
      };
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            tooltip: widget.isDark ? 'Light theme' : 'Dark theme',
            onPressed: () => widget.onThemeChanged(!widget.isDark),
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Card.filled(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Make today count',
                                  style: Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$completedCount of ${_tasks.length} tasks completed',
                                ),
                                const SizedBox(height: 12),
                                LinearProgressIndicator(
                                  value: _tasks.isEmpty
                                      ? 0
                                      : completedCount / _tasks.length,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SegmentedButton<TaskFilter>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: TaskFilter.all,
                              label: Text('All'),
                            ),
                            ButtonSegment(
                              value: TaskFilter.active,
                              label: Text('Active'),
                            ),
                            ButtonSegment(
                              value: TaskFilter.completed,
                              label: Text('Done'),
                            ),
                          ],
                          selected: {_filter},
                          onSelectionChanged: (values) {
                            setState(() => _filter = values.first);
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: visible.isEmpty
                            ? Center(
                                child: Text(
                                  _tasks.isEmpty
                                      ? 'No tasks yet. Tap + to add your first task.'
                                      : 'No tasks in this filter.',
                                  textAlign: TextAlign.center,
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: visible.length,
                                itemBuilder: (context, index) {
                                  final task = visible[index];
                                  return Card(
                                    key: ValueKey(task.id),
                                    child: ListTile(
                                      leading: Checkbox(
                                        value: task.completed,
                                        onChanged: (value) =>
                                            _toggleTask(task, value),
                                      ),
                                      title: Text(
                                        task.title,
                                        style: TextStyle(
                                          decoration: task.completed
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      subtitle: task.notes.isEmpty
                                          ? null
                                          : Text(
                                              task.notes,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                      onTap: () => _editTask(existing: task),
                                      trailing: PopupMenuButton<String>(
                                        tooltip: 'Task actions',
                                        onSelected: (action) {
                                          if (action == 'edit') {
                                            _editTask(existing: task);
                                          } else if (action == 'delete') {
                                            _deleteTask(task);
                                          }
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Edit'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editTask(),
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
    );
  }
}
