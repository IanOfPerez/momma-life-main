import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/services/backup_service.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/core/utils/download_helper.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final BackupService _service = BackupService();
  DateTime? _lastBackup;
  bool _creating = false;

  Future<void> _createBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Create a system backup?',
          style: GoogleFonts.fredoka(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AdminColors.textPrimary,
          ),
        ),
        content: Text(
          'This downloads a JSON snapshot of patients, pregnancies, health records, appointments, transactions, catalog, staff, and articles. Chat threads and passwords are excluded. Continue?',
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: AdminColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: AdminColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Backup'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _creating = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _BackupProgressDialog(),
    );

    try {
      final data = await _service.createBackup();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final json = const JsonEncoder.withIndent('  ').convert(data);
      downloadFile(
        utf8.encode(json),
        'mommalife_backup_$stamp.json',
        'application/json',
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      setState(() {
        _creating = false;
        _lastBackup = DateTime.now();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Backup downloaded. Keep the JSON file in a secure location.')),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      setState(() => _creating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create the backup: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lastBackup = _lastBackup != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(_lastBackup!)
        : 'No backup created in this session';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Backup',
            style: GoogleFonts.fredoka(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Download a copy of the clinic records for safekeeping.',
            style: GoogleFonts.nunito(
                fontSize: 13, color: AdminColors.textMuted),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 900
                  ? 560.0
                  : constraints.maxWidth;
              return SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AdminColors.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AdminColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AdminColors.accentPink,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.cloud_download_outlined,
                            color: AdminColors.primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Clinic data snapshot',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'The backup includes patient profiles, pregnancy records, vitals, symptoms, journals, appointments, transactions, articles, services, packages, events, staff, and user records. It does not include passwords or chat messages.',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AdminColors.textMuted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminColors.pageBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AdminColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.history,
                                size: 16, color: AdminColors.textMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                lastBackup,
                                style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    color: AdminColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _creating ? null : _createBackup,
                          icon: _creating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.backup_outlined, size: 18),
                          label: Text(_creating
                              ? 'Preparing backup…'
                              : 'Create Backup'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AdminColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BackupProgressDialog extends StatelessWidget {
  const _BackupProgressDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          Text(
            'Preparing backup…',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Reading patient and clinic records. Please keep this window open.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
                fontSize: 12, color: AdminColors.textMuted),
          ),
        ],
      ),
    );
  }
}
