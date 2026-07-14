import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/user.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';
import '../utils/open_login.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  void _syncControllers(SaleorUser user) {
    _firstNameController.text = user.firstName ?? '';
    _lastNameController.text = user.lastName ?? '';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = ref.read(stringsProvider);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(repositoryProvider).updateAccount(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
          );
      ref.invalidate(meProvider);
      if (mounted) {
        context.showAppMessage(strings.profileSaved);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authRevisionProvider);
    final strings = ref.watch(stringsProvider);
    final auth = ref.read(authServiceProvider);
    final me = ref.watch(meProvider);

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.profileTitle)),
        body: NeonPage(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 12),
                Text(strings.profileLoginHint),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final ok = await openLoginScreen(context, ref);
                    if (ok == true) ref.invalidate(meProvider);
                  },
                  child: Text(strings.goLogin),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.profileTitle)),
      body: NeonPage(
        child: me.when(
          loading: () => LoadingView(message: strings.loadingProfile),
          error: (error, _) => ErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(meProvider),
          ),
          data: (user) {
            if (user == null) {
              return EmptyView(
                message: strings.profileNotFound,
                icon: Icons.person_outline,
              );
            }
            return _ProfileForm(
              key: ValueKey(user.id),
              user: user,
              strings: strings,
              firstNameController: _firstNameController,
              lastNameController: _lastNameController,
              formKey: _formKey,
              saving: _saving,
              error: _error,
              onSave: _save,
              onSync: _syncControllers,
            );
          },
        ),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({
    super.key,
    required this.user,
    required this.strings,
    required this.firstNameController,
    required this.lastNameController,
    required this.formKey,
    required this.saving,
    required this.error,
    required this.onSave,
    required this.onSync,
  });

  final SaleorUser user;
  final AppStrings strings;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final GlobalKey<FormState> formKey;
  final bool saving;
  final String? error;
  final VoidCallback onSave;
  final void Function(SaleorUser user) onSync;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  @override
  void initState() {
    super.initState();
    widget.onSync(widget.user);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                NeonPanel(
                  child: Row(
                    children: [
                      PremiumIcon(
                        icon: user.isStaff ? Icons.badge_outlined : Icons.person,
                        size: 58,
                        iconSize: 28,
                        color: const Color(0xFF66F7FF),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              style: const TextStyle(
                                color: Color(0xFF9EA3B8),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Form(
                  key: widget.formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: widget.firstNameController,
                        decoration: InputDecoration(
                          labelText: widget.strings.firstName,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? widget.strings.firstNameRequired
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: widget.lastNameController,
                        decoration: InputDecoration(
                          labelText: widget.strings.lastName,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? widget.strings.lastNameRequired
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        initialValue: user.email,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: widget.strings.email,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      if (widget.error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          widget.error!,
                          style: TextStyle(color: Colors.red.shade300),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: widget.saving ? null : widget.onSave,
                        child: widget.saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(widget.strings.saveProfile),
                      ),
                    ],
                  ),
                ),
              ],
            );
  }
}
