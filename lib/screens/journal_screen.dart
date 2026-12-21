import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  static const _prompts = [
    'What is one small thing that went well today?',
    'What is taking up the most space in your mind right now?',
    'Who or what made you feel supported recently?',
    'What would you say to a friend who felt the way you feel today?',
    'What is one thing you can let go of tonight?',
    'Describe a moment today when you felt calm, even briefly.',
    'What do you need most right now, and how could you give yourself a little of it?',
  ];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
    'Nov', 'Dec'
  ];

  final _db = UserLogDatabase.instance;
  final _controller = TextEditingController();
  late int _promptIndex = DateTime.now().weekday - 1; // a new prompt each day

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Write something first')));
      return;
    }
    _db.addJournal(prompt: _prompts[_promptIndex], text: text);
    _db.addSession(module: 'Journaling prompt', seconds: 0); // marks it done
    _controller.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to your journal')));
  }

  String _when(DateTime t) =>
      '${t.day} ${_months[t.month - 1]}, ${TimeOfDay.fromDateTime(t).format(context)}';

  @override
  Widget build(BuildContext context) {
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
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  const HeaderText(small: 'Write it down', big: 'Journaling prompt'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_prompts[_promptIndex],
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4)),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => setState(() =>
                                _promptIndex = (_promptIndex + 1) % _prompts.length),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Show another prompt'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _controller,
                    minLines: 6,
                    maxLines: 10,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Write whatever comes to mind...',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                            color: Color(0xFFCDBDEB), width: 1.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                            color: Color(0xFFCDBDEB), width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(label: 'Save entry', onPressed: _save),
                  const SizedBox(height: 22),
                  // Redraws whenever a new entry is saved.
                  ListenableBuilder(
                    listenable: _db,
                    builder: (context, _) {
                      final recent = _db.journals.reversed.take(3).toList();
                      if (recent.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Recent entries',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          for (final e in recent) ...[
                            SizedBox(
                              width: double.infinity,
                              child: AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_when(e.time),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted)),
                                    const SizedBox(height: 4),
                                    Text(e.text,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 14, height: 1.4)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      );
                    },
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
