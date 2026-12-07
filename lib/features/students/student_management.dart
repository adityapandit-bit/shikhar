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
  String? error;
  String query = '';

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> classes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final classData = await supabase
          .from('learning_classes')
          .select('id, name')
          .eq('is_active', true)
          .order('name');

      final studentData = await supabase
          .from('profiles')
          .select('id, email, full_name, phone, is_active, assigned_class_id')
          .eq('role', 'student')
          .order('email');

      if (!mounted) return;

      setState(() {
        classes = List<Map<String, dynamic>>.from(classData);
        students = List<Map<String, dynamic>>.from(studentData);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  String _className(dynamic classId) {
    if (classId == null) return 'No programme assigned';

    final match = classes.firstWhere(
      (c) => c['id'].toString() == classId.toString(),
      orElse: () => <String, dynamic>{},
    );

    return match['name']?.toString() ?? 'Unknown programme';
  }

  List<Map<String, dynamic>> get _filtered {
    if (query.trim().isEmpty) return students;

    final q = query.trim().toLowerCase();

    return students.where((s) {
      final name = (s['full_name'] ?? '').toString().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      final cls = _className(s['assigned_class_id']).toLowerCase();
      return name.contains(q) || email.contains(q) || cls.contains(q);
    }).toList();
  }

  int get _unassigned =>
      students.where((s) => s['assigned_class_id'] == null).length;

  Future<void> _editStudent(Map<String, dynamic> student) async {
    final nameController = TextEditingController(
      text: student['full_name']?.toString() ?? '',
    );
    final phoneController = TextEditingController(
      text: student['phone']?.toString() ?? '',
    );

    String? classId = student['assigned_class_id']?.toString();
    bool active = student['is_active'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Student details',
                style: TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student['email']?.toString() ?? '',
                      style: const TextStyle(
                        color: AppColors.cyan,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: classId,
                      isExpanded: true,
                      dropdownColor: AppColors.surfaceLight,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Programme / Class',
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Not assigned'),
                        ),
                        ...classes.map((c) {
                          return DropdownMenuItem<String>(
                            value: c['id'].toString(),
                            child: Text(c['name'].toString()),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setDialogState(() => classId = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: active,
                      activeThumbColor: AppColors.cyan,
                      title: const Text(
                        'Account active',
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: const Text(
                        'Turn off to block login',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      onChanged: (value) {
                        setDialogState(() => active = value);
                      },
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
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final pickedClass = classId;
    final isActive = active;

    nameController.dispose();
    phoneController.dispose();

    if (saved != true) return;

    try {
      await supabase.from('profiles').update({
        'full_name': name,
        'phone': phone,
        'assigned_class_id': pickedClass,
        'is_active': isActive,
      }).eq('id', student['id']);

      _message('Student updated');
      await _load();
    } catch (e) {
      _message('Could not save: $e');
    }
  }

  Future<void> _quickAssign(Map<String, dynamic> student) async {
    if (classes.isEmpty) {
      _message('Add classes first in Manage Chapters.');
      return;
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: Text(
                  'Assign programme',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...classes.map((c) {
                final id = c['id'].toString();
                final isCurrent =
                    student['assigned_class_id']?.toString() == id;

                return ListTile(
                  leading: Icon(
                    isCurrent
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: AppColors.cyan,
                  ),
                  title: Text(
                    c['name'].toString(),
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.pop(sheetContext, id),
                );
              }),
            ],
          ),
        );
      },
    );

    if (picked == null) return;

    try {
      await supabase
          .from('profiles')
          .update({'assigned_class_id': picked})
          .eq('id', student['id']);

      _message('Programme assigned');
      await _load();
    } catch (e) {
      _message('Could not assign: $e');
    }
  }

  void _howToAddStudent() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'How to add a student',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Student accounts are created in Supabase:\n\n'
          '1. Supabase dashboard\n'
          '2. Authentication, then Users\n'
          '3. Add user, with email and password\n'
          '4. Turn on Auto Confirm\n\n'
          'The student then appears in this list. Assign a programme here '
          'so that only that content is visible to them.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'STUDENTS',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'How to add a student',
            onPressed: _howToAddStudent,
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.cyan),
              )
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load students.\n$error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.cyan,
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _statCard(
                                'Students',
                                students.length.toString(),
                                Icons.people_alt_outlined,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _statCard(
                                'Unassigned',
                                _unassigned.toString(),
                                Icons.help_outline,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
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
                              hintText: 'Search name, email or programme',
                              hintStyle: TextStyle(
                                color: AppColors.textMuted,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: AppColors.cyan,
                              ),
                            ),
                            onChanged: (value) =>
                                setState(() => query = value),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_filtered.isEmpty)
                          GlassCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                const Text(
                                  'No student accounts found.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: _howToAddStudent,
                                  child: const Text(
                                    'How do I add one?',
                                    style: TextStyle(color: AppColors.cyan),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._filtered.map(_studentCard),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _studentCard(Map<String, dynamic> student) {
    final name = (student['full_name'] ?? '').toString().trim();
    final email = (student['email'] ?? '').toString().trim();
    final active = student['is_active'] == true;
    final hasClass = student['assigned_class_id'] != null;

    final display = name.isEmpty ? email : name;
    final initial = display.isNotEmpty ? display[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _editStudent(student),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                        display,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  active ? Icons.check_circle : Icons.block,
                  color: active ? AppColors.success : AppColors.danger,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: hasClass
                            ? AppColors.border
                            : Colors.orangeAccent.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          hasClass
                              ? Icons.school_outlined
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: hasClass
                              ? AppColors.cyan
                              : Colors.orangeAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _className(student['assigned_class_id']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasClass
                                  ? Colors.white
                                  : Colors.orangeAccent,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => _quickAssign(student),
                  child: Text(
                    hasClass ? 'Change' : 'Assign',
                    style: const TextStyle(
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
