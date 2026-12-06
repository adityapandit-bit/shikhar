
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState
    extends State<StudentManagementScreen> {
  final supabase = Supabase.instance.client;
  final searchController = TextEditingController();

  List<Map<String, dynamic>> students = [];
  bool loading = true;

  static const green = Color(0xFF35E879);
  static const background = Color(0xFF090B0A);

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
    try {
      final result = await supabase
          .from('students')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        students = List<Map<String, dynamic>>.from(result);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('Could not load students: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> showStudentForm({Map<String, dynamic>? student}) async {
    final name = TextEditingController(
      text: student?['full_name'] ?? '',
    );
    final email = TextEditingController(
      text: student?['email'] ?? '',
    );
    final phone = TextEditingController(
      text: student?['phone'] ?? '',
    );

    String className = student?['class_name'] ?? '7';
    String course = student?['course_type'] ?? 'School';
    final isEditing = student != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF151C18),
              title: Text(
                isEditing ? 'Edit Student' : 'Add Student',
                style: const TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _field(name, 'Full Name'),
                    const SizedBox(height: 12),
                    _field(email, 'Email'),
                    const SizedBox(height: 12),
                    _field(phone, 'Phone'),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: className,
                      dropdownColor: const Color(0xFF151C18),
                      style: const TextStyle(color: Colors.white),
                      decoration: _decoration('Class'),
                      items: ['7', '8', '9', '10', '11', '12']
                          .map((v) => DropdownMenuItem(
                                value: v,
                                child: Text('Class $v'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => className = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: course,
                      dropdownColor: const Color(0xFF151C18),
                      style: const TextStyle(color: Colors.white),
                      decoration: _decoration('Course'),
                      items: ['School', 'NDA', 'SAT']
                          .map((v) => DropdownMenuItem(
                                value: v,
                                child: Text(v),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() => course = v);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          if (name.text.trim().isEmpty) {
                            showMessage('Enter student name');
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            final data = {
                              'full_name': name.text.trim(),
                              'email': email.text.trim().isEmpty
                                  ? null
                                  : email.text.trim(),
                              'phone': phone.text.trim().isEmpty
                                  ? null
                                  : phone.text.trim(),
                              'class_name': className,
                              'course_type': course,
                            };

                            if (isEditing) {
                              await supabase
                                  .from('students')
                                  .update(data)
                                  .eq('id', student['id']);
                            } else {
                              await supabase.from('students').insert(data);
                            }

                            if (!mounted) return;
                            Navigator.pop(dialogContext);
                            showMessage(
                              isEditing
                                  ? 'Student updated'
                                  : 'Student added',
                            );
                            await loadStudents();
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }
                            showMessage('Save failed: $e');
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    name.dispose();
    email.dispose();
    phone.dispose();
  }

  Future<void> deleteStudent(Map<String, dynamic> student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF151C18),
        title: const Text(
          'Delete Student?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Delete ${student['full_name']}?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase
          .from('students')
          .delete()
          .eq('id', student['id']);

      showMessage('Student deleted');
      await loadStudents();
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white60),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white24),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: green),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: _decoration(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.toLowerCase();

    final filtered = students.where((student) {
      final name =
          (student['full_name'] ?? '').toString().toLowerCase();
      final email =
          (student['email'] ?? '').toString().toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        title: const Text('Student Management'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.black,
        onPressed: () => showStudentForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Student'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Students',
              style: TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${students.length} students registered',
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: searchController,
              style: const TextStyle(color: Colors.white),
              onChanged: (_) => setState(() {}),
              decoration: _decoration('Search by name or email').copyWith(
                prefixIcon:
                    const Icon(Icons.search, color: Colors.white60),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(color: green),
                    )
                  : filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No students found',
                            style: TextStyle(color: Colors.white60),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadStudents,
                          child: ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final student = filtered[index];

                              return Card(
                                color: const Color(0xFF151C18),
                                margin:
                                    const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        green.withOpacity(0.15),
                                    child: const Icon(
                                      Icons.person,
                                      color: green,
                                    ),
                                  ),
                                  title: Text(
                                    student['full_name'] ?? '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Class ${student['class_name']} • '
                                    '${student['course_type']}\n'
                                    '${student['email'] ?? 'No email'}',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                    ),
                                  ),
                                  isThreeLine: true,
                                  trailing: PopupMenuButton<String>(
                                    color: const Color(0xFF202923),
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        showStudentForm(
                                            student: student);
                                      } else if (value == 'delete') {
                                        deleteStudent(student);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Text(
                                          'Edit',
                                          style: TextStyle(
                                              color: Colors.white),
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          'Delete',
                                          style: TextStyle(
                                              color: Colors.redAccent),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
