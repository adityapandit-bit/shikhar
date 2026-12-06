import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  final supabase = Supabase.instance.client;
  final searchController = TextEditingController();

  bool loading = true;
  List<Map<String, dynamic>> students = [];
  String query = '';

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadStudents() async {
    setState(() => loading = true);

    try {
      final data = await supabase
          .from('students')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        students = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Could not load students: $e');
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  List<Map<String, dynamic>> get filtered {
    if (query.trim().isEmpty) return students;
    final q = query.trim().toLowerCase();
    return students.where((s) {
      final name = (s['full_name'] ?? '').toString().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();
  }

  Future<void> showStudentForm({Map<String, dynamic>? student}) async {
    final nameController =
        TextEditingController(text: student?['full_name']?.toString() ?? '');
    final emailController =
        TextEditingController(text: student?['email']?.toString() ?? '');
    final phoneController =
        TextEditingController(text: student?['phone']?.toString() ?? '');
    final classController =
        TextEditingController(text: student?['class_name']?.toString() ?? '');
    final courseController = TextEditingController(
      text: student?['course_type']?.toString() ?? '',
    );

    final isEditing = student != null;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          isEditing ? 'Edit Student' : 'Add Student',
          style: const TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: classController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Class (example: Class 10)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: courseController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Course Type (example: Board Prep)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) return;
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final payload = {
      'full_name': nameController.text.trim(),
      'email': emailController.text.trim(),
      'phone': phoneController.text.trim(),
      'class_name': classController.text.trim(),
      'course_type': courseController.text.trim(),
    };

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    classController.dispose();
    courseController.dispose();

    if (result != true) return;

    try {
      if (isEditing) {
        await supabase
            .from('students')
            .update(payload)
            .eq('id', student['id']);
        message('Student updated');
      } else {
        await supabase.from('students').insert(payload);
        message('Student added');
      }
      await loadStudents();
    } catch (e) {
      message('Save failed: $e');
    }
  }

  Future<void> deleteStudent(Map<String, dynamic> student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Delete student?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'This will permanently remove '
          '${student['full_name'] ?? 'this student'}.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase.from('students').delete().eq('id', student['id']);
      message('Student deleted');
      await loadStudents();
    } catch (e) {
      message('Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'STUDENT MANAGEMENT',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadStudents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showStudentForm(),
        backgroundColor: AppColors.violet,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Student'),
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : RefreshIndicator(
                color: AppColors.cyan,
                onRefresh: loadStudents,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
                  children: [
                    Text(
                      '${students.length} students enrolled',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 2,
                      ),
                      child: TextField(
                        controller: searchController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          hintText: 'Search by name or email',
                          hintStyle: TextStyle(color: AppColors.textMuted),
                          prefixIcon: Icon(
                            Icons.search,
                            color: AppColors.cyan,
                          ),
                        ),
                        onChanged: (value) => setState(() => query = value),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (filtered.isEmpty)
                      const GlassCard(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No students found.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    else
                      ...filtered.map(studentCard),
                  ],
                ),
              ),
      ),
    );
  }

  Widget studentCard(Map<String, dynamic> student) {
    final name = (student['full_name'] ?? '').toString().trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final details = [
      student['class_name'],
      student['course_type'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' • ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? 'Unnamed' : name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    details.isEmpty
                        ? (student['email']?.toString() ?? '')
                        : details,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => showStudentForm(student: student),
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColors.cyan,
              ),
            ),
            IconButton(
              onPressed: () => deleteStudent(student),
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.danger,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
