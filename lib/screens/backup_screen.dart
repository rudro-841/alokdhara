import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/date_helpers.dart';
import '../core/user_log_database.dart';
import '../core/user_session.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// Shows cloud backup status for all moods, journals, sessions, and goals,
/// and lets the user export or restore a complete personal JSON backup.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _db = UserLogDatabase.instance;
  bool _syncing = false;
  bool _showJsonPreview = false;

  String _formatTimestamp(BuildContext context, DateTime? dt) {
    if (dt == null) return 'Automatic sync active';
    final time = TimeOfDay.fromDateTime(dt).format(context);
    return '${dt.day} ${monthShort[dt.month - 1]} ${dt.year} at $time';
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await userSession.saveToCloud();
      await _db.syncCloudBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All logs, journals, and profile synced to cloud.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not complete cloud sync: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _copyBackup() async {
    final json = _db.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Full backup JSON copied. Store it somewhere private and safe.',
        ),
      ),
    );
  }

  void _openRestoreSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _RestoreBackupSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_db, userSession]),
      builder: (context, _) {
        final moodCount = _db.moods.length;
        final journalCount = _db.journals.length;
        final sessionCount = _db.sessions.length;
        final backupJson = _showJsonPreview ? _db.exportBackupJson() : '';

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                WaveHeader(
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.pop(context),
                        icon:
                            const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                      const SizedBox(width: 4),
                      const Expanded(
                        child: HeaderText(
                          small: 'Safe and private',
                          big: 'Backup & data',
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ---------- Backed up counts ----------
                      Row(
                        children: [
                          _CountTile('$moodCount', 'Moods'),
                          const SizedBox(width: 10),
                          _CountTile('$journalCount', 'Journals'),
                          const SizedBox(width: 10),
                          _CountTile('$sessionCount', 'Sessions'),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // ---------- Automatic Cloud Backup ----------
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.cloud_done_outlined,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Cloud backup',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.lavender,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _db.isCloudConnected ? 'Active' : 'Local',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Every mood check-in, journal entry, wellness '
                                'session, and weekly goal is automatically '
                                'backed up to your private cloud account and '
                                'cached offline on your device.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Last verified backup: '
                                '${_formatTimestamp(context, _db.lastBackupAt)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (_syncing)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else
                                PrimaryButton(
                                  label: 'Back up & sync now',
                                  icon: Icons.cloud_upload_outlined,
                                  onPressed:
                                      _db.isCloudConnected ? _syncNow : null,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ---------- Personal JSON Export & Restore ----------
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Personal backup copy (JSON)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Save a complete offline copy of all your mood '
                                'logs, notes, journal entries, sessions, and '
                                'goals—or restore from a previous backup.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              PrimaryButton(
                                label: 'Copy full backup (JSON)',
                                icon: Icons.copy,
                                onPressed: _copyBackup,
                              ),
                              const SizedBox(height: 10),
                              PrimaryButton(
                                label: 'Restore from backup',
                                icon: Icons.restore,
                                outlined: true,
                                onPressed: _openRestoreSheet,
                              ),
                              const SizedBox(height: 6),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => setState(
                                    () => _showJsonPreview = !_showJsonPreview,
                                  ),
                                  icon: Icon(
                                    _showJsonPreview
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _showJsonPreview
                                        ? 'Hide backup preview'
                                        : 'Preview backup data',
                                  ),
                                ),
                              ),
                              if (_showJsonPreview) ...[
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  constraints: const BoxConstraints(
                                    maxHeight: 260,
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: AppColors.border),
                                  ),
                                  child: SingleChildScrollView(
                                    child: SelectableText(
                                      backupJson,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: AppCard(
                          color: AppColors.lavender,
                          borderColor: AppColors.lavender,
                          child: const Text(
                            'Privacy reminder: Unlike care summaries, a full '
                            'personal backup includes your private journal text '
                            'and mood notes. Only keep it where you trust.',
                            style: TextStyle(fontSize: 13, height: 1.45),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestoreBackupSheet extends StatefulWidget {
  const _RestoreBackupSheet();

  @override
  State<_RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<_RestoreBackupSheet> {
  final _controller = TextEditingController();
  bool _restoring = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (_restoring) return;
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Paste your JSON backup first.');
      return;
    }

    setState(() {
      _restoring = true;
      _error = null;
    });

    try {
      final result = await UserLogDatabase.instance.importBackupJson(raw);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      final msg = result.totalAdded == 0 && !result.goalsRestored
          ? 'Everything in this backup is already in your account.'
          : 'Restored ${result.moodsAdded} mood(s), '
              '${result.journalsAdded} journal(s), and '
              '${result.sessionsAdded} session(s).';
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _error = 'Invalid backup format. Please paste valid Alokdhara JSON.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not restore backup. Please check your connection.';
      });
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Restore from backup',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Paste a previously exported Alokdhara JSON backup. Existing '
              'entries will not be duplicated.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 10,
              decoration: InputDecoration(
                hintText: '{ "app": "Alokdhara", ... }',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFCDBDEB)),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ],
            const SizedBox(height: 16),
            if (_restoring)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              PrimaryButton(
                label: 'Restore backup',
                icon: Icons.restore,
                onPressed: _restore,
              ),
          ],
        ),
      ),
    );
  }
}
