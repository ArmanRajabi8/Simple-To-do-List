import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'AppDrawer.dart';

enum Priority { low, medium, high }

class Accueil extends StatelessWidget {
  final String userId;
  const Accueil({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return MyHomePage(title: 'bnuy Todo', userId: userId);
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title, required this.userId});
  final String title;
  final String userId;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      FirebaseFirestore.instance.collection('users').doc(widget.userId).collection('tasks');
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firestorePing());
  }

  Future<void> _firestorePing() async {
    try {
      await _tasksRef.limit(1).get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 8));
      if (!mounted) return;
     // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Firestore OK')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Firestore FAIL: $e')));
    }
  }
  Future<void> _addOrEditTask({String? docId, Map<String, dynamic>? existing}) async {
    final isEdit = docId != null;
    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final descCtrl = TextEditingController(text: existing?['description'] ?? '');
    DateTime? pickedDate = _toDate(existing?['dueDate']);
    Priority priority = _priorityFromString(existing?['priority'] as String?);

    await showModalBottomSheet(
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
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  runSpacing: 12,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(isEdit ? 'Edit task' : 'Add task',
                            style: Theme.of(context).textTheme.titleLarge),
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
                            label: Text(pickedDate == null ? 'No due date' : _formatDate(pickedDate!)),
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: pickedDate ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (d != null) setStateSB(() => pickedDate = d);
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
                          onPressed: (i) => setStateSB(() => priority = Priority.values[i]),
                          children: const [
                            Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Low')),
                            Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Med')),
                            Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('High')),
                          ],
                        )
                      ],
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        child: Text(isEdit ? 'Save' : 'Add'),
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty) return;

                          final data = <String, dynamic>{
                            'title': title,
                            'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                            'dueDate': pickedDate == null ? null : Timestamp.fromDate(pickedDate!),
                            'priority': priority.name,
                          };

                          if (isEdit) {
                            await _tasksRef.doc(docId).update(data);
                          } else {
                            await _tasksRef.add({
                              ...data,
                              'completed': false,
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                          }

                          if (!mounted) return;
                          Navigator.of(ctx).pop();
                        },
                      ),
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

  Future<void> _toggleComplete(String docId, bool current) {
    return _tasksRef.doc(docId).update({'completed': !current});
  }

  Future<void> _deleteTask(String docId) {
    return _tasksRef.doc(docId).delete();
  }

  @override
  Widget build(BuildContext context) {
    final q = _tasksRef.orderBy(FieldPath.documentId);


    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: q.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Firestore error: ${snap.error}'));
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) return _emptyState();

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data();
              final completed = (data['completed'] as bool?) ?? false;
              final title = (data['title'] as String?) ?? '';
              final desc = data['description'] as String?;
              final due = _toDate(data['dueDate']);
              final pr = _priorityFromString(data['priority'] as String?);

              return Dismissible(
                key: ValueKey(d.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.redAccent,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete_forever, color: Colors.white),
                ),
                onDismissed: (_) => _deleteTask(d.id),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: InkWell(
                    onLongPress: () => _addOrEditTask(docId: d.id, existing: data),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        children: [
                          Checkbox(
                            value: completed,
                            onChanged: (_) => _toggleComplete(d.id, completed),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    decoration: completed ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    if (due != null) ...[
                                      const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                      const SizedBox(width: 6),
                                      Text(_formatDate(due), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                      const SizedBox(width: 10),
                                    ],
                                    _priorityChip(pr),
                                  ],
                                ),
                                if (desc != null && desc.trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis),
                                ]
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _addOrEditTask(docId: d.id, existing: data),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          try {
            await _addOrEditTask();
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Add task error: $e')),
            );
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
      ),

    );
  }

  static DateTime? _toDate(dynamic ts) {
    if (ts == null) return null;
    if (ts is Timestamp) return ts.toDate();
    return null;
  }

  static Priority _priorityFromString(String? s) {
    return Priority.values.firstWhere(
          (p) => p.name == s,
      orElse: () => Priority.medium,
    );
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
      label: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _emptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.checklist_rtl, size: 80),
        const SizedBox(height: 20),
        Text('No tasks yet', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Tap "Add Task" to create your first item', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
