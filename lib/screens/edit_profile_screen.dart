import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/user_log_database.dart';
import '../core/user_session.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/wave_header.dart';

/// Specific section to open in [EditProfileScreen].
/// Pass `null` to show all sections at once.
enum EditProfileSection {
  about,
  emergency,
  careTeam,
  preferences,
  reminder,
  language,
  account,
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.section});

  final EditProfileSection? section;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // The choices the user can pick from.
  static const _pronounOptions = [
    'Prefer not to say',
    'she/her',
    'he/him',
    'they/them',
  ];
  static const _toneOptions = ['Gentle', 'Balanced', 'Direct'];
  static const _toneNotes = {
    'Gentle': 'Soft, warm and patient.',
    'Balanced': 'Caring but practical.',
    'Direct': 'Clear and straight to the point.',
  };
  static const _helpOptions = [
    'Breathing',
    'Music',
    'Walking',
    'Journaling',
    'Talking to a friend',
    'Sleep',
  ];
  static const _languageOptions = ['English', 'Bangla (Coming soon)'];

  final _formKey = GlobalKey<FormState>();

  // Text boxes start with the current values already filled in.
  late final _name = TextEditingController(text: userSession.name);
  late final _email = TextEditingController(text: userSession.email);
  late final _age = TextEditingController(text: userSession.age);
  late final _emName = TextEditingController(text: userSession.emergencyName);
  late final _emPhone = TextEditingController(text: userSession.emergencyPhone);
  late final _emRelationship =
      TextEditingController(text: userSession.emergencyRelationship);
  late final _doctorName = TextEditingController(text: userSession.doctorName);
  late final _doctorContact =
      TextEditingController(text: userSession.doctorContact);

  // Choices live here until the user presses Save.
  late String _pronouns = userSession.pronouns;
  late bool _hasDoctor = userSession.doctorName.isNotEmpty ||
      userSession.doctorContact.isNotEmpty;
  late String _tone = userSession.tone;
  late String _language = userSession.language;
  late int _avatarIndex = userSession.avatarIndex;
  late final Set<String> _helpsMe = {...userSession.helpsMe};
  late bool _reminderOn = userSession.reminderOn;
  late TimeOfDay _reminderTime = userSession.reminderTime;
  bool _saving = false;

  bool _show(EditProfileSection s) =>
      widget.section == null || widget.section == s;

  String get _headerSmall {
    return switch (widget.section) {
      EditProfileSection.about => 'Your identity',
      EditProfileSection.emergency => 'Someone you trust',
      EditProfileSection.careTeam => 'Doctor or therapist',
      EditProfileSection.preferences => 'Tailored to you',
      EditProfileSection.reminder => 'Stay consistent',
      EditProfileSection.language => 'App language',
      EditProfileSection.account => 'Keep your account safe',
      null => 'Make it yours',
    };
  }

  String get _headerBig {
    return switch (widget.section) {
      EditProfileSection.about => 'Edit profile',
      EditProfileSection.emergency => 'Emergency contact',
      EditProfileSection.careTeam => 'Care team',
      EditProfileSection.preferences => 'Comfort preferences',
      EditProfileSection.reminder => 'Daily reminder',
      EditProfileSection.language => 'Language',
      EditProfileSection.account => 'Account & security',
      null => 'Edit profile',
    };
  }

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
    _age.dispose();
    _emName.dispose();
    _emPhone.dispose();
    _emRelationship.dispose();
    _doctorName.dispose();
    _doctorContact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields')),
      );
      return;
    }

    setState(() => _saving = true);

    if (_show(EditProfileSection.about)) {
      try {
        // Keep Firebase Auth's displayName synced so it persists across restarts.
        await AuthService.instance.updateDisplayName(_name.text);
      } catch (_) {
        // Still save local session changes even if offline.
      }
    }

    // Update only the fields belonging to the active section (or all if null).
    userSession.update(
      name: _show(EditProfileSection.about) ? _name.text : null,
      pronouns: _show(EditProfileSection.about) ? _pronouns : null,
      age: _show(EditProfileSection.about) ? _age.text : null,
      avatarIndex: _show(EditProfileSection.about) ? _avatarIndex : null,
      emergencyName: _show(EditProfileSection.emergency) ? _emName.text : null,
      emergencyPhone:
          _show(EditProfileSection.emergency) ? _emPhone.text : null,
      emergencyRelationship:
          _show(EditProfileSection.emergency) ? _emRelationship.text : null,
      doctorName: _show(EditProfileSection.careTeam)
          ? (_hasDoctor ? _doctorName.text : '')
          : null,
      doctorContact: _show(EditProfileSection.careTeam)
          ? (_hasDoctor ? _doctorContact.text : '')
          : null,
      language: _show(EditProfileSection.language) ? _language : null,
      tone: _show(EditProfileSection.preferences) ? _tone : null,
      helpsMe: _show(EditProfileSection.preferences) ? _helpsMe : null,
      reminderOn: _show(EditProfileSection.reminder) ? _reminderOn : null,
      reminderTime: _show(EditProfileSection.reminder) ? _reminderTime : null,
    );

    var cloudSaved = true;
    try {
      await userSession.saveToCloud();
    } catch (e) {
      cloudSaved = false;
      debugPrint('Failed to save profile to Firestore: $e');
    }

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cloudSaved
              ? 'Changes saved'
              : 'Saved locally. Cloud sync will retry when online.',
        ),
      ),
    );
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
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (deleted == true && mounted) {
      userSession.clear();
      UserLogDatabase.instance.clear(); // delete the mood and journal data too
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final typedName = _name.text.trim();
    final initial = (typedName.isEmpty ? 'Friend' : typedName)
        .characters
        .first
        .toUpperCase();
    final showSaveBar = widget.section != EditProfileSection.account;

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
                  Expanded(
                    child: HeaderText(small: _headerSmall, big: _headerBig),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // ---------- Avatar & About you ----------
                    if (_show(EditProfileSection.about)) ...[
                      _Section(
                        title: 'Your avatar',
                        children: [
                          Center(
                            child: CircleAvatar(
                              radius: 36,
                              backgroundColor:
                                  UserSession.avatarColors[_avatarIndex],
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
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
                                    onTap: () =>
                                        setState(() => _avatarIndex = i),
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
                                          ? const Icon(
                                              Icons.check,
                                              size: 20,
                                              color: AppColors.primaryDark,
                                            )
                                          : null,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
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
                            readOnly: true,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Age',
                            hint: 'Enter your age (e.g. 22)',
                            controller: _age,
                            keyboardType: TextInputType.number,
                            validator: Validators.ageOptional,
                          ),
                          const SizedBox(height: 16),
                          const _Label('Pronouns (optional)'),
                          _ChoiceRow(
                            options: _pronounOptions,
                            selected: _pronouns,
                            onSelected: (v) => setState(() => _pronouns = v),
                          ),
                        ],
                      ),
                    ],

                    // ---------- Emergency contact ----------
                    if (_show(EditProfileSection.emergency))
                      _Section(
                        title: 'Emergency contact',
                        note: 'Someone you trust. They are the person the '
                            '"Get help" button offers to call.',
                        children: [
                          AppTextField(
                            label: 'Contact name *',
                            hint: 'Who should we call?',
                            controller: _emName,
                            validator: (v) => Validators.required(
                              v,
                              'Please enter an emergency contact name',
                            ),
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Phone number *',
                            hint: '+880 1XXX XXXXXX',
                            controller: _emPhone,
                            keyboardType: TextInputType.phone,
                            validator: Validators.phoneRequired,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Relationship *',
                            hint: 'For example: mother, sister, friend',
                            controller: _emRelationship,
                            validator: (v) => Validators.required(
                              v,
                              'Please enter your relationship with this contact',
                            ),
                          ),
                        ],
                      ),

                    // ---------- Care team ----------
                    if (_show(EditProfileSection.careTeam))
                      _Section(
                        title: 'Care team',
                        note:
                            'Optional. Let us know if you see a doctor or therapist.',
                        children: [
                          const _Label('Do you have a doctor or therapist?'),
                          _ChoiceRow(
                            options: const ['No', 'Yes'],
                            selected: _hasDoctor ? 'Yes' : 'No',
                            onSelected: (v) => setState(() {
                              _hasDoctor = v == 'Yes';
                              if (!_hasDoctor) {
                                _doctorName.clear();
                                _doctorContact.clear();
                              }
                            }),
                          ),
                          if (_hasDoctor) ...[
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Doctor or therapist name *',
                              hint: 'Dr. Name',
                              controller: _doctorName,
                              validator: (v) => Validators.required(
                                v,
                                'Please enter your doctor or therapist name',
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'Email or phone *',
                              hint: 'How to reach them',
                              controller: _doctorContact,
                              validator: (v) => Validators.required(
                                v,
                                'Please enter your doctor\'s email or phone',
                              ),
                            ),
                          ],
                        ],
                      ),

                    // ---------- Preferences ----------
                    if (_show(EditProfileSection.preferences))
                      _Section(
                        title: 'Comfort preferences',
                        children: [
                          const _Label(
                              'How should your companion talk to you?'),
                          _ChoiceRow(
                            options: _toneOptions,
                            selected: _tone,
                            onSelected: (v) => setState(() => _tone = v),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _toneNotes[_tone] ?? '',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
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
                                  color: on ? Colors.white : AppColors.textDark,
                                ),
                                side: BorderSide(
                                  color: on
                                      ? AppColors.primary
                                      : const Color(0xFFCDBDEB),
                                ),
                                onSelected: (v) => setState(
                                  () => v
                                      ? _helpsMe.add(option)
                                      : _helpsMe.remove(option),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),

                    // ---------- Daily reminder ----------
                    if (_show(EditProfileSection.reminder))
                      _Section(
                        title: 'Daily check-in reminder',
                        note:
                            'Pick a calm time of day to check in with yourself.',
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Enable daily reminder'),
                            subtitle: const Text(
                              'Reminders start working once notifications are set up.',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: _reminderOn,
                            onChanged: (v) => setState(() => _reminderOn = v),
                          ),
                          if (_reminderOn) ...[
                            const SizedBox(height: 8),
                            PrimaryButton(
                              label: 'Time: ${_reminderTime.format(context)}',
                              icon: Icons.access_time,
                              outlined: true,
                              onPressed: _pickTime,
                            ),
                          ],
                        ],
                      ),

                    // ---------- Language ----------
                    if (_show(EditProfileSection.language))
                      _Section(
                        title: 'Language',
                        note:
                            'Choose your preferred language for the app interface.',
                        children: [
                          _ChoiceRow(
                            options: _languageOptions,
                            selected: _language == 'English'
                                ? 'English'
                                : 'Bangla (Coming soon)',
                            onSelected: (v) => setState(() {
                              _language = v == 'English' ? 'English' : 'Bangla';
                            }),
                          ),
                          if (_language != 'English')
                            const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: Text(
                                'Full Bangla translation is coming soon. Your '
                                'preference will be saved now.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),

                    // ---------- Account & security ----------
                    if (_show(EditProfileSection.account))
                      _Section(
                        title: 'Account & security',
                        note:
                            'Manage your password or permanently delete your account.',
                        children: [
                          PrimaryButton(
                            label: 'Change password',
                            icon: Icons.lock_outline,
                            outlined: true,
                            onPressed: _openChangePassword,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: _confirmDelete,
                              icon: const Icon(Icons.delete_outline),
                              label: const Text(
                                'Delete my account',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                                side: const BorderSide(
                                  color: AppColors.danger,
                                  width: 1.5,
                                ),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),

                    if (showSaveBar) ...[
                      if (_saving)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: CircularProgressIndicator(),
                        )
                      else
                        PrimaryButton(label: 'Save changes', onPressed: _save),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _saving ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ],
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
              Text(
                title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              if (note != null) ...[
                const SizedBox(height: 4),
                Text(
                  note!,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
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
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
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
            color: on ? AppColors.primary : const Color(0xFFCDBDEB),
          ),
          onSelected: (_) => onSelected(option),
        );
      }).toList(),
    );
  }
}

/// The pop-up form for changing the Firebase Auth password.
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
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await AuthService.instance.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      );

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Password updated')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AuthService.friendlyErrorMessage(
          e,
          isReauth: true,
          fallback: 'Could not update password. Please try again.',
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Change password',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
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
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13),
                ),
              ],
              const SizedBox(height: 20),
              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                PrimaryButton(label: 'Update password', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Confirmation dialog that re-authenticates and deletes the Firebase account.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await AuthService.instance.deleteAccount(
        currentPassword: _password.text,
        beforeDelete: (uid) => FirestoreService.instance.deleteAllUserData(uid),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AuthService.friendlyErrorMessage(
          e,
          isReauth: true,
          fallback: 'Could not delete account. Please try again.',
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your Alokdhara account and clears your '
              'data. Enter your password to confirm.',
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Current password',
              hint: 'Enter your password',
              controller: _password,
              isPassword: true,
              validator: (v) =>
                  Validators.required(v, 'Enter your password to confirm'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          TextButton(
            onPressed: _delete,
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
      ],
    );
  }
}
