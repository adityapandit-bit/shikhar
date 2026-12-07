import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

enum _StudentFilter { all, assigned, unassigned, blocked }

class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  SupabaseClient get _supabase => Supabase.instance.client;

  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  String _query = '';
  _StudentFilter _filter = _StudentFilter.all;

  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _classes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _supabase
            .from('learning_classes')
            .select('id, name, is_active')
            .order('name'),
        _supabase
            .from('profiles')
            .select('id, email, full_name, phone, is_active, assigned_class_id')
            .eq('role', 'student')
            .order('email'),
      ]);

      if (!mounted) return;
      setState(() {
        _classes = List<Map<String, dynamic>>.from(results[0]);
        _students = List<Map<String, dynamic>>.from(results[1]);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.friendlyError(e);
        _loading = false;
      });
    }
  }

  String _className(Object? id) {
    if (id == null) return 'No programme assigned';
    final key = id.toString();
    for (final c in _classes) {
      if (c['id'].toString() == key) {
        final name = c['name'].toString();
        return c['is_active'] == false ? '$name (inactive)' : name;
      }
    }
    return 'Unknown programme';
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _students.where((s) {
      final hasClass = s['assigned_class_id'] != null;
      final isActive = s['is_active'] == true;

      switch (_filter) {
        case _StudentFilter.all:
          break;
        case _StudentFilter.assigned:
          if (!hasClass) return false;
        case _StudentFilter.unassigned:
          if (hasClass) return false;
        case _StudentFilter.blocked:
          if (isActive) return false;
      }

      if (q.isEmpty) return true;
      final haystack = '${s['full_name'] ?? ''} ${s['email'] ?? ''} '
              '${s['phone'] ?? ''} ${_className(s['assigned_class_id'])}'
          .toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  Future<void> _edit(Map<String, dynamic> student) async {
    final nameController =
        TextEditingController(text: student['full_name']?.toString() ?? '');
    final phoneController =
        TextEditingController(text: student['phone']?.toString() ?? '');

    final rawClassId = student['assigned_class_id']?.toString();
    final dropdownItems = _classes
        .where(
          (c) => c['is_active'] == true || c['id'].toString() == rawClassId,
        )
        .map(
          (c) => MapEntry(
            c['id'].toString(),
            c['is_active'] == false
                ? '${c['name']} (inactive)'
                : c['name'].toString(),
          ),
        )
        .toList();

    var classId = AppFormatters.safeDropdownValue(
      rawClassId,
      dropdownItems.map((e) => e.key),
    );
    var active = student['is_active'] == true;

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
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 14),
                const SectionLabel(
                  'PROGRAMME / CLASS',
                  padding: EdgeInsets.only(bottom: 6),
                ),
                AppDropdown(
                  value: classId,
                  hint: 'Not assigned',
                  allowNull: true,
                  nullLabel: 'Not assigned',
                  items: dropdownItems,
                  onChanged: (v) => setDialog(() => classId = v),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: active,
                  title: const Text('Account active'),
                  subtitle: const Text(
                    'Turn off to block student access',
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

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    nameController.dispose();
    phoneController.dispose();
    if (saved != true) return;

    try {
      await _supabase.from('profiles').update({
        'full_name': name,
        'phone': phone,
        'assigned_class_id': classId,
        'is_active': active,
      }).eq('id', student['id']);
      if (mounted) {
        showAppSnackBar(context, 'Student updated', isSuccess: true);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not save: ${AppFormatters.friendlyError(e)}',
          isError: true,
        );
      }
    }
  }

  void _howToAdd() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('How to add a student'),
        content: const Text(
          '1. Open the Supabase dashboard.\n'
          '2. Go to Authentication → Users.\n'
          '3. Create a user with email and password.\n'
          '4. Enable Auto Confirm User.\n\n'
          'Once created, pull to refresh here and tap the student to assign their programme.',
        ),
        actions: [
          ElevatedButton(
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
        _students.where((s) => s['assigned_class_id'] == null).length;
    final blocked = _students.where((s) => s['is_active'] != true).length;
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('STUDENTS & ACCESS'),
        actions: [
          IconButton(
            tooltip: 'How to add students',
            onPressed: _howToAdd,
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: AppBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorStateView(
                    message: 'Could not load students.\n$_error',
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        SizedBox(
                          height: 118,
                          child: Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Total',
                                  value: _students.length.toString(),
                                  icon: Icons.people_alt_outlined,
                                  accent: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Unassigned',
                                  value: unassigned.toString(),
                                  icon: Icons.warning_amber_rounded,
                                  accent: AppColors.warning,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: StatCard(
                                  title: 'Blocked',
                                  value: blocked.toString(),
                                  icon: Icons.block_rounded,
                                  accent: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search name, email, phone or programme',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _filterChip('All', _StudentFilter.all),
                              const SizedBox(width: 8),
                              _filterChip('Assigned', _StudentFilter.assigned),
                              const SizedBox(width: 8),
                              _filterChip(
                                'Unassigned',
                                _StudentFilter.unassigned,
                              ),
                              const SizedBox(width: 8),
                              _filterChip('Blocked', _StudentFilter.blocked),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SectionLabel('STUDENTS (${filtered.length})'),
                        if (filtered.isEmpty)
                          EmptyStateCard(
                            icon: Icons.people_outline,
                            title: _students.isEmpty
                                ? 'No students yet'
                                : 'No matching students',
                            subtitle: _students.isEmpty
                                ? 'Add student accounts in Supabase Auth and tap refresh.'
                                : 'Try a different search query or filter.',
                            action: _students.isEmpty
                                ? OutlinedButton.icon(
                                    onPressed: _howToAdd,
                                    icon: const Icon(
                                      Icons.help_outline_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('How to add a student'),
                                  )
                                : null,
                          )
                        else
                          ...filtered.map(_card),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _filterChip(String label, _StudentFilter value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? AppColors.violet : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      side: BorderSide(
        color: selected ? AppColors.violet : AppColors.border,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _card(Map<String, dynamic> s) {
    final name = (s['full_name'] ?? '').toString().trim();
    final email = (s['email'] ?? '').toString();
    final phone = (s['phone'] ?? '').toString().trim();
    final display = name.isEmpty ? email : name;
    final active = s['is_active'] == true;
    final hasClass = s['assigned_class_id'] != null;
    final classColor = hasClass ? AppColors.primary : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: () => _edit(s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarBadge(name: name, fallback: email),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        display,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.heading(size: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          phone,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                StatusBadge(
                  label: active ? 'Active' : 'Blocked',
                  color: active ? AppColors.success : AppColors.danger,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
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
