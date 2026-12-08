import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'update_info.dart';
import 'update_service.dart';

/// Checks GitHub Releases for a newer build and shows the in-app prompt.
/// Safe to call on startup — does nothing on failure or when up to date.
Future<void> maybeShowUpdatePrompt(BuildContext context) async {
  // Web builds have no APK to sideload — never show the OTA prompt there.
  if (kIsWeb) return;
  final info = await UpdateService.checkForUpdate();
  if (info == null) return;
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !info.force,
    builder: (dialogContext) =>
        _UpdateDialog(info: info, parentContext: context),
  );
}

class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog({required this.info, required this.parentContext});

  final AppUpdateInfo info;
  final BuildContext parentContext;

  @override
  Widget build(BuildContext dialogContext) {
    final notes = info.notes
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(5)
        .toList();

    return PopScope(
      canPop: !info.force,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        icon: Icon(
          info.force ? Icons.system_update_alt_rounded : Icons.new_releases_outlined,
          color: AppColors.violet,
          size: 34,
        ),
        title: Text(
          info.force ? 'Update zaroori hai' : 'Naya update available hai',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SHIKHAR ${info.versionName} (build ${info.versionCode})',
              style: AppFonts.heading(size: 15, weight: FontWeight.w700),
            ),
            if (info.force) ...[
              const SizedBox(height: 6),
              Text(
                'Sahi se chalne ke liye pehle update install karna zaroori hai.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...notes.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    line,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Update karo dabayein → download shuru hoga → notification bar se APK tap karke install karein.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          if (!info.force)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Baad mein'),
            ),
          ElevatedButton.icon(
            onPressed: () => _startUpdate(dialogContext),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Update karo'),
          ),
        ],
      ),
    );
  }

  Future<void> _startUpdate(BuildContext dialogContext) async {
    final started = await UpdateService.openDownload(info);
    if (started) {
      if (dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
      return;
    }
    if (parentContext.mounted) {
      ScaffoldMessenger.of(parentContext).showSnackBar(
        const SnackBar(
          content: Text(
            'Download nahi khul paaya. GitHub releases page khud kholne ki koshish karein.',
          ),
        ),
      );
    }
  }
}
