import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'AppDrawer.dart';

void main() {
  runApp(const MyApp(userId: ''));
}

class MyApp extends StatelessWidget {
  final String userId;
  const MyApp({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Modern Todo Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: MyHomePage(title: 'Modern Todo', userId: userId),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title, required this.userId});

  final String title;
  final String userId;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

enum Priority { low, medium, high }

class Task {
  final String id;
  String title;
  String? description;
  DateTime? dueDate;
  Priority priority;
  bool completed;
  final DateTime createdAt;

  Task({
    required this.id,
    required this.title,
    this.description,
    this.dueDate,
    this.priority = Priority.medium,
    this.completed = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Task copyWith({
    String? title,
    String? description,
    DateTime? dueDate,
    Priority? priority,
    bool? completed,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      createdAt: createdAt,
    );
  }
}

class _MyHomePageState extends State<MyHomePage> with TickerProviderStateMixin {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey();
  final List<Task> _tasks = [];
  final Random _rnd = Random();
  bool _googleInited = false;

  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (!_googleInited) {
        await GoogleSignIn.instance.initialize();
        _googleInited = true;
      }

      final googleUser = await GoogleSignIn.instance.authenticate(
        scopeHint: ['email'],
      );

      final googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );


      return FirebaseAuth.instance.signInWithCredential(credential);
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled') return null;
      rethrow;
    }
  }

  void _showAddSheet({Task? editTask, int? editIndex}) {
    final isEdit = editTask != null;
    final titleCtrl = TextEditingController(text: editTask?.title ?? '');
    final descCtrl = TextEditingController(text: editTask?.description ?? '');
    DateTime? pickedDate = editTask?.dueDate;
    Priority priority = editTask?.priority ?? Priority.medium;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (ctx, setStateSB) {
              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Wrap(
                  runSpacing: 12,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEdit ? 'Edit task' : 'Add task',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        )
                      ],
                    ),
                    TextField(
                      controller: titleCtrl,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_month),
                            label: Text(
                              pickedDate == null
                                  ? 'No due date'
                                  : _formatDate(pickedDate!),
                            ),
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: pickedDate ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (d != null) {
                                setStateSB(() => pickedDate = d);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ToggleButtons(
                          isSelected: [
                            priority == Priority.low,
                            priority == Priority.medium,
                            priority == Priority.high
                          ],
                          onPressed: (i) {
                            setStateSB(() {
                              priority = Priority.values[i];
                            });
                          },
                          children: const [
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Low'),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Med'),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('High'),
                            ),
                          ],
                        )
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            child: Text(isEdit ? 'Save' : 'Add'),
                            onPressed: () {
                              final title = titleCtrl.text.trim();
                              if (title.isEmpty) return;

                              if (isEdit && editIndex != null) {
                                final updated = _tasks[editIndex].copyWith(
                                  title: title,
                                  description: descCtrl.text.trim().isEmpty
                                      ? null
                                      : descCtrl.text.trim(),
                                  dueDate: pickedDate,
                                  priority: priority,
                                );
                                setState(() {
                                  _tasks[editIndex] = updated;
                                });
                              } else {
                                final newTask = Task(
                                  id: '${DateTime.now().millisecondsSinceEpoch}_${_rnd.nextInt(9999)}',
                                  title: title,
                                  description: descCtrl.text.trim().isEmpty
                                      ? null
                                      : descCtrl.text.trim(),
                                  dueDate: pickedDate,
                                  priority: priority,
                                );
                                _insertTaskAtTop(newTask);
                              }

                              Navigator.of(ctx).pop();
                            },
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _insertTaskAtTop(Task task) {
    _tasks.insert(0, task);
    _listKey.currentState?.insertItem(
      0,
      duration: const Duration(milliseconds: 350),
    );
  }

  void _removeTaskAt(int index) {
    final removed = _tasks.removeAt(index);
    _listKey.currentState?.removeItem(
      index,
          (context, animation) =>
          _buildItem(removed, index, animation, removedItem: true),
      duration: const Duration(milliseconds: 300),
    );

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted "${removed.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            _tasks.insert(index, removed);
            _listKey.currentState?.insertItem(
              index,
              duration: const Duration(milliseconds: 300),
            );
          },
        ),
      ),
    );
  }

  void _toggleComplete(int index) {
    setState(() {
      final t = _tasks[index];
      _tasks[index] = t.copyWith(completed: !t.completed);
    });
  }

  static String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Widget _priorityChip(Priority p) {
    final color = {
      Priority.low: Colors.green,
      Priority.medium: Colors.orange,
      Priority.high: Colors.redAccent
    }[p]!;
    final text = {'low': 'Low', 'medium': 'Med', 'high': 'High'}[p.name]!;
    return Chip(
      label: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildItem(
      Task task,
      int index,
      Animation<double> animation, {
        bool removedItem = false,
      }) {
    return SizeTransition(
      sizeFactor: animation,
      axisAlignment: 0.0,
      child: Dismissible(
        key: ValueKey(task.id),
        direction: DismissDirection.endToStart,
        background: Container(
          color: Colors.redAccent,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Icon(Icons.delete_forever, color: Colors.white),
        ),
        onDismissed: (_) => _removeTaskAt(index),
        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            onLongPress: () => _showAddSheet(editTask: task, editIndex: index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Checkbox(
                      key: ValueKey<bool>(task.completed),
                      value: task.completed,
                      onChanged: (_) => _toggleComplete(index),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 300),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: task.completed ? Colors.grey : Colors.black87,
                            decoration:
                            task.completed ? TextDecoration.lineThrough : null,
                          ),
                          child: Text(task.title),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (task.dueDate != null)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _formatDate(task.dueDate!),
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                              ),
                            _priorityChip(task.priority),
                          ],
                        ),
                        if (task.description != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            task.description!,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          )
                        ]
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () =>
                        _showAddSheet(editTask: task, editIndex: index),
                    tooltip: 'Edit',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasTasks = _tasks.isNotEmpty;
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.login),
            onPressed: () async {
              try {
                final cred = await signInWithGoogle();
                if (cred != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Signed in')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sign in cancelled')),
                  );
                }
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sign in failed')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () {
              setState(() {
                _tasks.sort((a, b) {
                  if (a.completed != b.completed) return a.completed ? 1 : -1;
                  if (a.priority != b.priority) {
                    return b.priority.index - a.priority.index;
                  }
                  if (a.dueDate == null && b.dueDate != null) return 1;
                  if (a.dueDate != null && b.dueDate == null) return -1;
                  return a.dueDate?.compareTo(b.dueDate ?? DateTime(2100)) ?? 0;
                });
              });
            },
          )
        ],
      ),
      body: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: hasTasks
              ? Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: AnimatedList(
              key: _listKey,
              initialItemCount: _tasks.length,
              itemBuilder: (context, index, animation) {
                final task = _tasks[index];
                return _buildItem(task, index, animation);
              },
            ),
          )
              : _emptyState(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(),
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),
    );
  }

  Widget _emptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: Tween(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(
              parent: AnimationController(
                vsync: this,
                duration: const Duration(milliseconds: 800),
              )..forward(),
              curve: Curves.easeOut,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(24),
            child: Icon(
              Icons.checklist_rtl,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('No tasks yet', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Tap "Add Task" to create your first item',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
