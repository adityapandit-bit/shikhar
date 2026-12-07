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

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final c = await supabase
          .from('learning_classes')
          .select('id, name')
          .eq('is_active', true)
          .order('name');
      final s = await supabase
          .from('profiles')
          .select('id, email, full_name, phone, is_active, assigned_class_id')
          .eq('role', 'student')
          .order('email');
      if (!mounted) return;
      setState(() {
        classes = List<Map<String, dynamic>>.from(c);
        students = List<Map<String, dynamic>>.from(s);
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _className(dynamic id) {
    if (id == null) return 'No programme assigned';
    for (final c in classes) {
      if (c['id'].toString() == id.toString()) return c['name'].toString();
    }
    return 'Unknown programme';
  }

  List<Map<String, dynamic>> get _filtered {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return students;
    return students.where((s) {
      final text = '${s['full_name'] ?? ''} ${s['email'] ?? ''} '
              '${_className(s['assigned_class_id'])}'
          .toLowerCase();
      return text.contains(q);
    }).toList();
  }

  Future<void> _edit(Map<String, dynamic> student) async {
    final nameC =
        TextEditingController(text: student['full_name']?.toString() ?? '');
    final phoneC =
        TextEditingController(text: student['phone']?.toString() ?? '');
    String? classId = student['assigned_class_id']?.toString();
    bool active = student['is_active'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: const Text('Student details'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student['email']?.toString() ?? '',
                  style: const TextStyle(color: AppColors.cyan, fontSize: 13),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameC,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: classId,
                  isExpanded: true,
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration:
                      const InputDecoration(labelText: 'Programme / Class'),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Not assigned'),
                    ),
                    ...classes.map((c) => DropdownMenuItem<String>(
                          value: c['id'].toString(),
                          child: Text(c['name'].toString()),
                        )),
                  ],
                  onChanged: (v) => setDialog(() => classId = v),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: active,
                  title: const Text('Account active'),
                  subtitle: const Text(
                    'Turn off to block access',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  onChanged: (v) => setDialog(() => active = v),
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
        ),
      ),
    );

    final name = nameC.text.trim();
    final phone = phoneC.text.trim();
    nameC.dispose();
    phoneC.dispose();
    if (saved != true) return;

    try {
      await supabase.from('profiles').update({
        'full_name': name,
        'phone': phone,
        'assigned_class_id': classId,
        'is_active': active,
      }).eq('id', student['id']);
      _message('Student updated');
      await _load();
    } catch (e) {
      _message('Could not save: $e');
    }
  }

  void _howToAdd() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('How to add a student'),
        content: const Text(
          '1. Open Supabase dashboard\n'
          '2. Authentication, then Users\n'
          '3. Add user with email and password\n'
          '4. Turn on Auto Confirm\n\n'
          'The student will appear here. Then assign a programme.',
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
    final unassigned =
        students.where((s) => s['assigned_class_id'] == null).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('STUDENTS & ACCESS'),
        actions: [
          IconButton(
            onPressed: _howToAdd,
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: AppBackground(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load students.\n$error',
                        textAlign: TextAlign.center,
                        style:
                            const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: StatCard(
                                title: 'Students',
                                value: students.length.toString(),
                                icon: Icons.people_alt_outlined,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: StatCard(
                                title: 'Unassigned',
                                value: unassigned.toString(),
                                icon: Icons.warning_amber_rounded,
                                accent: AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            hintText: 'Search name, email or programme',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (v) => setState(() => query = v),
                        ),
                        const SizedBox(height: 20),
                        const SectionLabel('ALL STUDENTS'),
                        if (_filtered.isEmpty)
                          const GlassCard(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No student accounts found.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        else
                          ..._filtered.map(_card),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> s) {
    final name = (s['full_name'] ?? '').toString().trim();
    final email = (s['email'] ?? '').toString();
    final display = name.isEmpty ? email : name;
    final active = s['is_active'] == true;
    final hasClass = s['assigned_class_id'] != null;
    final classColor = hasClass ? AppColors.cyan : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _edit(s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      display.isEmpty ? '?' : display[0].toUpperCase(),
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
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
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
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: classColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Icon(Icons.school_outlined, size: 16, color: classColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _className(s['assigned_class_id']),
                      style: TextStyle(
                        color: classColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Text(
                    'Edit',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
