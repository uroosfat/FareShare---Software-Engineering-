// US10: choose a new password when you have forgotten the old one, without email.
// You prove it is you with your IBA email AND the phone number saved on your profile.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../password_rule.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import '../widgets/app_button.dart';
import '../widgets/error_message.dart';
import '../widgets/help_hint.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// A plain-words reason the form cannot be sent yet, or null when it is ready.
  String? _problemWithForm() {
    if (_emailController.text.trim().isEmpty || _phoneController.text.trim().isEmpty) {
      return 'Enter your IBA email and the phone number saved on your profile.';
    }
    final passwordProblem = passwordRuleProblem(_newPasswordController.text);
    if (passwordProblem != null) return passwordProblem;
    if (_newPasswordController.text != _confirmController.text) return 'The two passwords do not match.';
    return null;
  }

  Future<void> _resetPassword() async {
    final problem = _problemWithForm();
    if (problem != null) {
      setState(() => _errorMessage = problem);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await api.post('/auth/reset-password', {
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'new_password': _newPasswordController.text,
      });
      if (!mounted) return;
      snack(context, 'Password changed. Log in with your new password.');
      context.go('/login');
    } on ApiException catch (apiProblem) {
      if (mounted) setState(() => _errorMessage = apiProblem.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot password'),
        actions: const [
          HelpHint(
            title: 'How does this work?',
            text: 'We check your IBA email and the phone number saved on your profile. '
                'If they match, you can choose a new password. No email is sent. '
                'After 5 wrong tries the email is locked for 15 minutes.',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.huge),
        children: [
          const Text('Enter your email and the phone number saved on your profile, then choose a new password.'),
          const SizedBox(height: AppSpacing.large),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'IBA email', hintText: 'name.erp@khi.iba.edu.pk'),
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number on your profile', hintText: '0300 1234567'),
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            controller: _newPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'New password',
              helperText: 'At least 8 characters, including one number.',
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            controller: _confirmController,
            obscureText: true,
            onSubmitted: (_) => _resetPassword(),
            decoration: const InputDecoration(labelText: 'Confirm new password'),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.medium),
            ErrorMessage(message: _errorMessage!),
          ],
          const SizedBox(height: AppSpacing.large),
          AppButton(
            label: 'Change password',
            isLoading: _isSaving,
            loadingLabel: 'Changing...',
            expandToFullWidth: true,
            onPressed: _resetPassword,
          ),
          const SizedBox(height: AppSpacing.small),
          AppButton(
            label: 'Back to log in',
            kind: AppButtonKind.secondary,
            expandToFullWidth: true,
            onPressed: _isSaving ? null : () => context.go('/login'),
          ),
        ],
      ),
    );
  }
}
