import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/student.dart';
import '../services/student_service.dart';
import 'student_form_page.dart';

class StudentListPage extends StatefulWidget {
  const StudentListPage({super.key});

  @override
  State<StudentListPage> createState() => _StudentListPageState();
}

class _StudentListPageState extends State<StudentListPage> {
  final StudentService _service = StudentService();
  late Future<List<Student>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.list();
  }

  void _refresh() {
    setState(() {
      _future = _service.list();
    });
    print("refreshed");
  }

  void _openForm({Student? student}) {
    Navigator.of(context)
        .push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentFormPage(student: student),
      ),
    )
    .then((_) {
      if (!mounted) return;
      _refresh();
    });
  }

  Future<void> _confirmDelete(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text(
          'This will permanently remove ${student.fullName} (${student.enrollmentNumber}).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || student.id == null) return;
    try {
      await _service.delete(student.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${student.fullName}')),
      );
      _refresh();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('New student'),
      ),
      body: FutureBuilder<List<Student>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          final students = snapshot.data ?? const <Student>[];
          if (students.isEmpty) {
            return _EmptyState(onCreate: () => _openForm());
          }
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _StudentTable(
                        students: students,
                        onEdit: (s) => _openForm(student: s),
                        onDelete: _confirmDelete,
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _StudentTable extends StatelessWidget {
  const _StudentTable({
    required this.students,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Student> students;
  final ValueChanged<Student> onEdit;
  final ValueChanged<Student> onDelete;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat.yMMMd();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Enrollment #')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Date of birth')),
            DataColumn(label: Text('Actions')),
          ],
          rows: [
            for (final s in students)
              DataRow(cells: [
                DataCell(Text(s.fullName)),
                DataCell(Text(s.enrollmentNumber)),
                DataCell(Text(s.email)),
                DataCell(Text(
                  s.dateOfBirth == null ? '—' : dateFmt.format(s.dateOfBirth!),
                )),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => onEdit(s),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onDelete(s),
                    ),
                  ],
                )),
              ]),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.school_outlined, size: 64, color: Colors.grey),
          const SizedBox(height: 12),
          Text('No students yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Add the first student'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(
              'Could not load students',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
