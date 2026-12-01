import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../app_state.dart';
import '../widgets/app_button.dart';
import '../theme/app_theme.dart';
import '../utils.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name = TextEditingController(text: '${auth.user?['full_name'] ?? ''}');
  late final TextEditingController _phone = TextEditingController(text: '${auth.user?['phone'] ?? ''}');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Full name cannot be empty.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await api.put('/me', {'full_name': _name.text.trim(), 'phone': _phone.text.trim()});
      await auth.refreshUser();
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = auth.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.huge),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number'),
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            enabled: false,
            controller: TextEditingController(text: '${u?['email'] ?? ''}'),
            decoration: const InputDecoration(labelText: 'IBA email (cannot be changed)'),
          ),
          const SizedBox(height: AppSpacing.medium),
          TextField(
            enabled: false,
            controller: TextEditingController(text: capitalize('${u?['gender'] ?? ''}')),
            decoration: const InputDecoration(labelText: 'Gender (locked)'),
          ),
          const SizedBox(height: AppSpacing.tight),
          Text('Gender is locked after sign-up because it controls gender-specific trips.',
              style: Theme.of(context).textTheme.bodySmall),
          if (_error != null) ...[const SizedBox(height: AppSpacing.medium), errorText(context, _error!)],
          const SizedBox(height: AppSpacing.huge),
          AppButton(
            label: 'Save changes',
            onPressed: _save,
            isLoading: _saving,
            expandToFullWidth: true,
          ),
        ],
      ),
    );
  }
}
