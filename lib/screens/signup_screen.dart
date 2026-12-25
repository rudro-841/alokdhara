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

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const _pronounOptions = [
    'Prefer not to say',
    'she/her',
    'he/him',
    'they/them',
  ];
  static const _ageOptions = [
    'Prefer not to say',
    'Under 18',
    '18-24',
    '25-34',
    '35 or older',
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

  final _formKey = GlobalKey<FormState>();

  // Account
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Emergency contact (mandatory)
  final _emNameController = TextEditingController();
  final _emPhoneController = TextEditingController();
  final _emRelationshipController = TextEditingController();

  // Care team (optional: user chooses Yes or No)
  bool _hasDoctor = false;
  final _doctorNameController = TextEditingController();
  final _doctorContactController = TextEditingController();

  // About you & preferences
  int _avatarIndex = 0;
  String _pronouns = 'Prefer not to say';
  String _ageRange = 'Prefer not to say';
  String _tone = 'Gentle';
  final Set<String> _helpsMe = {};
  bool _reminderOn = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 21, minute: 0);

  bool _agreed = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Redraw the avatar letter as the user types their name.
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emNameController.dispose();
    _emPhoneController.dispose();
    _emRelationshipController.dispose();
    _doctorNameController.dispose();
    _doctorContactController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (picked != null) setState(() => _reminderTime = picked);
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms and Privacy Policy'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim();

      final credential = await AuthService.instance.signup(
        name: name,
        email: email,
        password: _passwordController.text,
      );

      // Populate all profile details into the session.
      userSession.update(
        name: name,
        email: credential.user?.email ?? email,
        pronouns: _pronouns,
        ageRange: _ageRange,
        avatarIndex: _avatarIndex,
        emergencyName: _emNameController.text,
        emergencyPhone: _emPhoneController.text,
        emergencyRelationship: _emRelationshipController.text,
        doctorName: _hasDoctor ? _doctorNameController.text : '',
        doctorContact: _hasDoctor ? _doctorContactController.text : '',
        tone: _tone,
        helpsMe: _helpsMe,
        reminderOn: _reminderOn,
        reminderTime: _reminderTime,
      );

      final user = credential.user;
      if (user != null) {
        // Capture full profile map immediately and write to Firestore before
        // binding live listeners so initial values are never overwritten.
        final profileData = userSession.toFirestoreMap();
        try {
          await FirestoreService.instance.saveProfile(user.uid, profileData);
        } catch (e) {
          debugPrint('Initial Firestore profile save failed: $e');
        }
        userSession.bindToUser(
          user.uid,
          authName: name,
          authEmail: user.email ?? email,
        );
        UserLogDatabase.instance.bindToUser(user.uid);
      }

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AuthService.friendlyErrorMessage(
              e,
              fallback: 'Could not create account. Please try again.',
            ),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typedName = _nameController.text.trim();
    final initial = (typedName.isEmpty ? 'Friend' : typedName)
        .characters
        .first
        .toUpperCase();

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            WaveHeader(
              child: Row(
                children: [
                  if (Navigator.canPop(context)) ...[
                    IconButton(
                      tooltip: 'Back',
                      onPressed:
                          _isLoading ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    const SizedBox(width: 4),
                  ],
                  const Expanded(
                    child: HeaderText(
                      small: 'A calm space, just for you',
                      big: 'Create your account',
                    ),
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
                    // ---------- Account ----------
                    _Section(
                      title: 'Account details',
                      children: [
                        AppTextField(
                          label: 'Name or nickname *',
                          hint: 'What should we call you?',
                          controller: _nameController,
                          validator: Validators.name,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Email *',
                          hint: 'you@example.com',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Password *',
                          hint: 'At least 8 characters',
                          controller: _passwordController,
                          isPassword: true,
                          validator: Validators.password,
                        ),
                      ],
                    ),

                    // ---------- Avatar ----------
                    _Section(
                      title: 'Your avatar',
                      children: [
                        Center(
                          child: CircleAvatar(
                            radius: 34,
                            backgroundColor:
                                UserSession.avatarColors[_avatarIndex],
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 26,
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
                                  onTap: _isLoading
                                      ? null
                                      : () => setState(() => _avatarIndex = i),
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

                    // ---------- About you ----------
                    _Section(
                      title: 'About you',
                      note: 'Optional. Helps personalize your space.',
                      children: [
                        const _Label('Pronouns'),
                        _ChoiceRow(
                          options: _pronounOptions,
                          selected: _pronouns,
                          onSelected: (v) => setState(() => _pronouns = v),
                        ),
                        const SizedBox(height: 16),
                        const _Label('Age range'),
                        _ChoiceRow(
                          options: _ageOptions,
                          selected: _ageRange,
                          onSelected: (v) => setState(() => _ageRange = v),
                        ),
                      ],
                    ),

                    // ---------- Emergency contact (mandatory) ----------
                    _Section(
                      title: 'Emergency contact (Required)',
                      note: 'Someone you trust. They are the person the '
                          '"Get help" button offers to call when you need support.',
                      children: [
                        AppTextField(
                          label: 'Contact name *',
                          hint: 'Who should we call?',
                          controller: _emNameController,
                          validator: (v) => Validators.required(
                            v,
                            'Please enter an emergency contact name',
                          ),
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Phone number *',
                          hint: '+880 1XXX XXXXXX',
                          controller: _emPhoneController,
                          keyboardType: TextInputType.phone,
                          validator: Validators.phoneRequired,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Relationship *',
                          hint: 'For example: mother, sister, friend',
                          controller: _emRelationshipController,
                          validator: (v) => Validators.required(
                            v,
                            'Please enter your relationship with this contact',
                          ),
                        ),
                      ],
                    ),

                    // ---------- Care team (Yes / No option) ----------
                    _Section(
                      title: 'Care team',
                      note: 'Let us know if you currently see a doctor or therapist.',
                      children: [
                        const _Label('Do you have a doctor or therapist?'),
                        _ChoiceRow(
                          options: const ['No', 'Yes'],
                          selected: _hasDoctor ? 'Yes' : 'No',
                          onSelected: (v) => setState(() {
                            _hasDoctor = v == 'Yes';
                            if (!_hasDoctor) {
                              _doctorNameController.clear();
                              _doctorContactController.clear();
                            }
                          }),
                        ),
                        if (_hasDoctor) ...[
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Doctor or therapist name *',
                            hint: 'Dr. Name',
                            controller: _doctorNameController,
                            validator: (v) => Validators.required(
                              v,
                              'Please enter your doctor or therapist name',
                            ),
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Doctor email or phone *',
                            hint: 'How to reach them',
                            controller: _doctorContactController,
                            validator: (v) => Validators.required(
                              v,
                              'Please enter your doctor\'s email or phone',
                            ),
                          ),
                        ],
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
                              onSelected: _isLoading
                                  ? null
                                  : (v) => setState(
                                        () => v
                                            ? _helpsMe.add(option)
                                            : _helpsMe.remove(option),
                                      ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Daily check-in reminder'),
                          subtitle: const Text(
                            'Reminders start working once notifications are set up.',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: _reminderOn,
                          onChanged: _isLoading
                              ? null
                              : (v) => setState(() => _reminderOn = v),
                        ),
                        if (_reminderOn)
                          PrimaryButton(
                            label: 'Time: ${_reminderTime.format(context)}',
                            icon: Icons.access_time,
                            outlined: true,
                            onPressed: _isLoading ? null : _pickTime,
                          ),
                      ],
                    ),

                    // ---------- Terms ----------
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: CheckboxListTile(
                        value: _agreed,
                        onChanged: _isLoading
                            ? null
                            : (v) => setState(() => _agreed = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'I agree to the Terms and Privacy Policy',
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(),
                      )
                    else
                      PrimaryButton(
                        label: 'Create account',
                        onPressed: _submit,
                      ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Already have an account?',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.pushReplacementNamed(
                                    context,
                                    '/login',
                                  ),
                          child: const Text('Log in'),
                        ),
                      ],
                    ),
                    const Text(
                      'Your mood data stays private. You choose what to share '
                      'with your care team.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.textMuted,
                      ),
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
