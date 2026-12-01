import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../widgets/error_message.dart';
import '../widgets/app_button.dart';
import '../theme/app_theme.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _gender = 'female';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_name.text.trim().isEmpty) return 'Enter your full name.';
    if (!_email.text.trim().toLowerCase().endsWith('@khi.iba.edu.pk')) {
      return 'Use your IBA email (name.erp@khi.iba.edu.pk).';
    }
    final pw = _password.text;
    if (pw.length < 8 || !RegExp(r'[0-9]').hasMatch(pw)) {
      return 'Password must be at least 8 characters and include one number.';
    }
    if (pw != _confirm.text) return 'The two passwords do not match.';
    return null;
  }

  Future<void> _submit() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.register(
        fullName: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        gender: _gender,
        phone: _phone.text.trim(),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/login')),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.huge, 0, AppSpacing.huge, AppSpacing.huge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Create account', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.tight),
                  const Text('Use your IBA email to join FareShare'),
                  const SizedBox(height: AppSpacing.huge),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Full name', hintText: 'e.g. Uroos Fatima'),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'IBA email',
                      hintText: 'name.erp@khi.iba.edu.pk',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  const Text('Gender'),
                  const SizedBox(height: AppSpacing.small),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'female', label: Text('Female')),
                      ButtonSegment(value: 'male', label: Text('Male')),
                    ],
                    selected: {_gender},
                    onSelectionChanged: (s) => setState(() => _gender = s.first),
                  ),
                  const SizedBox(height: AppSpacing.tight),
                  Text(
                    'Gender cannot be changed after sign-up. It is used for gender-specific trips.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone number', hintText: '03XX XXXXXXX'),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      helperText: 'At least 8 characters, including one number.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirm password'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.medium),
                    ErrorMessage(message: _error!),
                  ],
                  const SizedBox(height: AppSpacing.huge),
                  AppButton(
                    label: 'Sign up',
                    onPressed: _submit,
                    isLoading: _loading,
                    expandToFullWidth: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
