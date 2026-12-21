import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/user_session.dart';
import '../core/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';
import '../core/user_log_database.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // The choices the user can pick from.
  static const _pronounOptions = ['Prefer not to say', 'she/her', 'he/him', 'they/them'];
  static const _ageOptions = ['Prefer not to say', 'Under 18', '18-24', '25-34', '35 or older'];
  static const _toneOptions = ['Gentle', 'Balanced', 'Direct'];
  static const _toneNotes = {
    'Gentle': 'Soft, warm and patient.',
    'Balanced': 'Caring but practical.',
    'Direct': 'Clear and straight to the point.',
  };
  static const _helpOptions = [
    'Breathing', 'Music', 'Walking', 'Journaling', 'Talking to a friend', 'Sleep'
  ];

  final _formKey = GlobalKey<FormState>();

  // Text boxes start with the current values already filled in.
  late final _name = TextEditingController(text: userSession.name);
  late final _email = TextEditingController(text: userSession.email);
  late final _emName = TextEditingController(text: userSession.emergencyName);
  late final _emPhone = TextEditingController(text: userSession.emergencyPhone);
  late final _emRelationship =
  TextEditingController(text: userSession.emergencyRelationship);
  late final _doctorName = TextEditingController(text: userSession.doctorName);
  late final _doctorContact =
  TextEditingController(text: userSession.doctorContact);

  // Choices live here until the user presses Save.
  late String _pronouns = userSession.pronouns;
  late String _ageRange = userSession.ageRange;
  late String _tone = userSession.tone;
  late String _language = userSession.language;
  late int _avatarIndex = userSession.avatarIndex;
  late final Set<String> _helpsMe = {...userSession.helpsMe};
  late bool _reminderOn = userSession.reminderOn;
  late TimeOfDay _reminderTime = userSession.reminderTime;

  @override
  void initState() {
    super.initState();
    // Redraw the avatar letter while the user types their name.
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _emName.dispose();
    _emPhone.dispose();
    _emRelationship.dispose();
    _doctorName.dispose();
    _doctorContact.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields')),
      );
      return;
    }
    // This one call updates every screen that reads the session.
    userSession.update(
      name: _name.text,
      email: _email.text,
      pronouns: _pronouns,
      ageRange: _ageRange,
      avatarIndex: _avatarIndex,
      emergencyName: _emName.text,
      emergencyPhone: _emPhone.text,
      emergencyRelationship: _emRelationship.text,
      doctorName: _doctorName.text,
      doctorContact: _doctorContact.text,
      language: _language,
      tone: _tone,
      helpsMe: _helpsMe,
      reminderOn: _reminderOn,
      reminderTime: _reminderTime,
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.pop(context);
  }

  Future<void> _pickTime() async {
    final picked =
    await showTimePicker(context: context, initialTime: _reminderTime);
    if (picked != null) setState(() => _reminderTime = picked);
  }

  void _openChangePassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // lets the sheet rise above the keyboard
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This clears your profile in the app. Deleting your data on the '
              'server will be added when the database is connected.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      userSession.clear();
      UserLogDatabase.instance.clear(); // delete the mood and journal data too
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final typedName = _name.text.trim();
    final initial =
    (typedName.isEmpty ? 'Friend' : typedName).characters.first.toUpperCase();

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
                  const HeaderText(small: 'Make it yours', big: 'Edit profile'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // ---------- Avatar ----------
                    _Section(
                      title: 'Your avatar',
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 36,
                            backgroundColor:
                            UserSession.avatarColors[_avatarIndex],
                            child: Text(initial,
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            UserSession.avatarColors.length,
                                (i) {
                              final selected = i == _avatarIndex;
                              return Semantics(
                                button: true,
                                selected: selected,
                                label: 'Avatar color ${i + 1}',
                                excludeSemantics: true,
                                child: InkResponse(
                                  onTap: () => setState(() => _avatarIndex = i),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: UserSession.avatarColors[i],
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primary
                                            : Colors.transparent,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: selected
                                        ? const Icon(Icons.check,
                                        size: 20,
                                        color: AppColors.primaryDark)
                                        : null,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    // ---------- About you ----------
                    _Section(
                      title: 'About you',
                      children: [
                        AppTextField(
                          label: 'Name or nickname',
                          hint: 'What should we call you?',
                          controller: _name,
                          validator: Validators.name,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Email',
                          hint: 'you@example.com',
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 16),
                        const _Label('Pronouns (optional)'),
                        _ChoiceRow(
                          options: _pronounOptions,
                          selected: _pronouns,
                          onSelected: (v) => setState(() => _pronouns = v),
                        ),
                        const SizedBox(height: 16),
                        const _Label('Age range (optional)'),
                        _ChoiceRow(
                          options: _ageOptions,
                          selected: _ageRange,
                          onSelected: (v) => setState(() => _ageRange = v),
                        ),
                      ],
                    ),

                    // ---------- Emergency contact ----------
                    _Section(
                      title: 'Emergency contact',
                      note: 'Someone you trust. They are the person the '
                          '"Get help" button offers to call.',
                      children: [
                        AppTextField(
                          label: 'Contact name',
                          hint: 'Who should we call?',
                          controller: _emName,
                          validator: (v) {
                            if (_emPhone.text.trim().isNotEmpty &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Add the contact name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Phone number',
                          hint: '+880 1XXX XXXXXX',
                          controller: _emPhone,
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (_emName.text.trim().isNotEmpty &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Add a phone number for this contact';
                            }
                            return Validators.phoneOptional(v);
                          },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Relationship',
                          hint: 'For example: sister, friend',
                          controller: _emRelationship,
                        ),
                      ],
                    ),

                    // ---------- Care team ----------
                    _Section(
                      title: 'Care team',
                      note: 'Optional. Your doctor or therapist.',
                      children: [
                        AppTextField(
                          label: 'Name',
                          hint: 'Doctor or therapist',
                          controller: _doctorName,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Email or phone',
                          hint: 'How to reach them',
                          controller: _doctorContact,
                        ),
                      ],
                    ),

                    // ---------- Preferences ----------
                    _Section(
                      title: 'Preferences',
                      children: [

                        const _Label('How should your companion talk to you?'),
                        _ChoiceRow(
                          options: _toneOptions,
                          selected: _tone,
                          onSelected: (v) => setState(() => _tone = v),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(_toneNotes[_tone] ?? '',
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textMuted)),
                        ),
                        const SizedBox(height: 16),
                        const _Label('What helps me (pick any)'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _helpOptions.map((option) {
                            final on = _helpsMe.contains(option);
                            return FilterChip(
                              label: Text(option),
                              selected: on,
                              showCheckmark: false,
                              backgroundColor: Colors.white,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                  color: on ? Colors.white : AppColors.textDark),
                              side: BorderSide(
                                  color: on
                                      ? AppColors.primary
                                      : const Color(0xFFCDBDEB)),
                              onSelected: (v) => setState(
                                      () => v ? _helpsMe.add(option) : _helpsMe.remove(option)),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Daily check-in reminder'),
                          subtitle: const Text(
                              'Reminders start working once notifications are set up.',
                              style: TextStyle(fontSize: 12)),
                          value: _reminderOn,
                          onChanged: (v) => setState(() => _reminderOn = v),
                        ),
                        if (_reminderOn)
                          PrimaryButton(
                            label: 'Time: ${_reminderTime.format(context)}',
                            icon: Icons.access_time,
                            outlined: true,
                            onPressed: _pickTime,
                          ),
                      ],
                    ),

                    // ---------- Account ----------
                    _Section(
                      title: 'Account',
                      children: [
                        PrimaryButton(
                          label: 'Change password',
                          icon: Icons.lock_outline,
                          outlined: true,
                          onPressed: _openChangePassword,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _confirmDelete,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete my account',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w500)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: const BorderSide(
                                  color: AppColors.danger, width: 1.5),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),

                    PrimaryButton(label: 'Save changes', onPressed: _save),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small helper widgets used only by this screen.
// ---------------------------------------------------------------------------

/// A white card with a title, an optional note, and some content.
class _Section extends StatelessWidget {
  const _Section({required this.title, this.note, required this.children});

  final String title;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              if (note != null) ...[
                const SizedBox(height: 4),
                Text(note!,
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: AppColors.textMuted)),
              ],
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
    );
  }
}

/// A row of options where exactly one can be chosen.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final on = option == selected;
        return ChoiceChip(
          label: Text(option),
          selected: on,
          showCheckmark: false,
          backgroundColor: Colors.white,
          selectedColor: AppColors.primary,
          labelStyle: TextStyle(color: on ? Colors.white : AppColors.textDark),
          side: BorderSide(
              color: on ? AppColors.primary : const Color(0xFFCDBDEB)),
          onSelected: (_) => onSelected(option),
        );
      }).toList(),
    );
  }
}

/// The pop-up form for changing the password (demo only for now).
class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(
        content: Text('Password changed (demo only, no database yet)')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
          20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Change password',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Current password',
                hint: 'Your current password',
                controller: _current,
                isPassword: true,
                validator: (v) =>
                    Validators.required(v, 'Enter your current password'),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'New password',
                hint: 'At least 8 characters',
                controller: _new,
                isPassword: true,
                validator: Validators.password,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Confirm new password',
                hint: 'Type it again',
                controller: _confirm,
                isPassword: true,
                validator: (v) =>
                v != _new.text ? 'Passwords do not match' : null,
              ),
              const SizedBox(height: 20),
              PrimaryButton(label: 'Update password', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}