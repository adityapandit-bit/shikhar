import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_widgets.dart';

/// Minimal, role-aware profile screen shared by students and admins.
///
/// Data is passed in by the caller (dashboards already hold the profile
/// fields in memory) so this screen never issues extra queries.
class ProfileScreen extends StatelessWidget {
  final String name;
  final String email;
  final String roleLabel;

  /// Student programme name (e.g. "Class 9", "NDA"). Null for non-students.
  final String? programme;

  /// Account status for students ("Active" / "Blocked"). Null for admins.
  final bool? isActive;

  /// Signs the user out. The caller owns the confirmation dialog + navigation.
  final Future<void> Function() onSignOut;

  const ProfileScreen({
    super.key,
    required this.name,
    required this.email,
    required this.roleLabel,
    required this.onSignOut,
    this.programme,
    this.isActive,
  });

  String get _displayName => name.trim().isEmpty ? roleLabel : name.trim();

  @override
  Widget build(BuildContext context) {
    final programmeLabel = (programme ?? '').trim();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(context),
                    const SizedBox(height: 20),
                    _identityCard(programmeLabel),
                    const SizedBox(height: 24),
                    const SectionLabel('APPEARANCE'),
                    _appearanceCard(),
                    const SizedBox(height: 24),
                    const SectionLabel('ACCOUNT'),
                    _accountCard(programmeLabel),
                    const SizedBox(height: 26),
                    _signOutButton(context),
                    const SizedBox(height: 18),
                    const AppFooter(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        AppTopIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Back',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Profile',
            style: AppFonts.heading(size: 18, letterSpacing: 0.4),
          ),
        ),
      ],
    );
  }

  Widget _identityCard(String programmeLabel) {
    final statusColor = isActive == false
        ? AppColors.danger
        : AppColors.success;
    final statusLabel = isActive == false ? 'Blocked' : 'Active';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      child: Column(
        children: [
          AvatarBadge(
            name: _displayName,
            fallback: email,
            size: 92,
            radius: 26,
          ),
          const SizedBox(height: 16),
          Text(
            _displayName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.heading(size: 21, weight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            email.trim().isEmpty ? 'No email on file' : email,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              StatusBadge(label: roleLabel, color: AppColors.primary),
              if (programmeLabel.isNotEmpty)
                StatusBadge(
                  label: programmeLabel,
                  color: AppColors.primary,
                ),
              if (isActive != null)
                StatusBadge(label: statusLabel, color: statusColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _appearanceCard() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.palette_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Theme',
                  style: AppFonts.heading(size: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Choose Light, Dark, or follow your device setting.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          const ThemeModeSwitcher(compact: false),
        ],
      ),
    );
  }

  Widget _accountCard(String programmeLabel) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Name', _displayName),
          const Divider(height: 18),
          _row('Email', email.trim().isEmpty ? 'Not set' : email, copyable: true),
          const Divider(height: 18),
          _row('Role', roleLabel),
          if (programmeLabel.isNotEmpty) ...[
            const Divider(height: 18),
            _row('Programme', programmeLabel),
          ],
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool copyable = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: copyable && value.isNotEmpty
          ? () {
              Clipboard.setData(ClipboardData(text: value));
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 92,
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (copyable && value.isNotEmpty)
              Icon(
                Icons.copy_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
          ],
        ),
      ),
    );
  }

  Widget _signOutButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => onSignOut(),
      icon: const Icon(Icons.logout_rounded, size: 19),
      label: const Text('Sign out'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.danger,
        side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
