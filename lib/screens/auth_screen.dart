// Login, account creation, password reset and the staff/admin login.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/logo_mark.dart';
import 'package:lockerfy/widgets/sheets.dart';

// ---------- validation rules shared by the forms on this screen ----------

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
// Letters (any language), spaces and . ' - only; 2 to 50 characters.
final _nameRe = RegExp(r"^[\p{L}][\p{L} .'-]{1,49}$", unicode: true);

String? _emailRule(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Enter your email.';
  if (!_emailRe.hasMatch(t)) return 'Enter a valid email like lockerfy@items.com.';
  return null;
}

/// Rule for NEW passwords (create account): 8+ characters with a letter and a digit.
String? _newPasswordRule(String? v) {
  final t = v ?? '';
  if (t.isEmpty) return 'Enter a password.';
  if (t.length < 8) return 'Use at least 8 characters.';
  if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
    return 'Include at least one letter and one number.';
  }
  return null;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  int _tab = 0; // 0 = Log in, 1 = Create account
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Opens the customer home and removes the login screen from the back stack.
  void _enterApp() {
    context.read<NavProvider>().setTab(0);
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.home, (r) => false);
  }

  /// Validates the form, then logs in or creates the account.
  Future<void> _submit() async {
    if (_busy) return; // ignore double taps
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final err = _tab == 0
        ? await auth.login(_email.text, _password.text)
        : await auth.register(_name.text, _email.text, _password.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    _enterApp();
  }

  /// Shows the staff or admin login sheet and opens the matching screen after success.
  Future<void> _roleLogin({required bool admin}) async {
    final ok = await showAppSheet<bool>(context, builder: (_) => _RoleSheet(admin: admin));
    if (ok != true || !mounted) return;
    context.read<NavProvider>().setTab(0);
    Navigator.of(context).pushNamedAndRemoveUntil(admin ? Routes.admin : Routes.staff, (r) => false);
  }

  Future<void> _forgot() async {
    await showAppSheet<void>(context, builder: (_) => const _ResetSheet());
  }

  /// Switches between "Log in" and "Create account" and clears the form.
  void _switchTab(int i) {
    setState(() {
      _tab = i;
      _error = null;
      _name.clear();
      _email.clear();
      _password.clear();
      _obscure = true;
    });
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final login = _tab == 0;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LogoMark(size: 48, boxed: false),
                const SizedBox(height: 28),
                Text(login ? 'Welcome back' : 'Create your account',
                    style: ts(context, 30, w: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 8),
                Text(login ? 'Sign in to reserve and manage lockers.' : 'It takes a few seconds. No card needed.',
                    style: ts(context, 17, color: p.muted)),
                const SizedBox(height: 22),
                SegmentedTabs(
                  labels: const ['Log in', 'Create account'],
                  index: _tab,
                  onChanged: _switchTab,
                ),
                const SizedBox(height: 24),
                // The name field only exists on the "Create account" tab.
                if (!login) ...[
                  AppTextField(
                    controller: _name,
                    label: 'Full name',
                    hint: 'Siraj Paudyal',
                    autovalidate: true,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return 'Enter your full name.';
                      if (!_nameRe.hasMatch(t)) return 'Use letters only, at least 2 characters.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'lockerfy@items.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autovalidate: true,
                  validator: _emailRule,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  hint: 'Lockerfy@2026',
                  obscure: _obscure,
                  autovalidate: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  
                  suffix: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: p.muted),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  

                  validator: (v) {
                    // Logging in only needs a non-empty password; the strong-password
                    // rule applies to new accounts.
                    if (login) {
                      return (v == null || v.isEmpty) ? 'Enter your password.' : null;
                    }
                    return _newPasswordRule(v);
                  },
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(_error!, style: ts(context, 14, color: p.red, w: FontWeight.w600)),
                  ),
                if (login)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgot,
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      child: Text('Forgot password?',
                          style: ts(context, 16, w: FontWeight.w700, color: p.primary)),
                    ),
                  )
                else
                  const SizedBox(height: 16),
                PrimaryButton(label: login ? 'Sign in' : 'Create account', onPressed: _submit, loading: _busy),
                // Staff and admin login are only offered on the "Log in" tab.
                if (login) ...[
                  const SizedBox(height: 20),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      children: [
                        TextButton(
                          onPressed: () => _roleLogin(admin: false),
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          child: Text('Staff login',
                              style: ts(context, 18, w: FontWeight.w700, color: p.primary)),
                        ),
                        TextButton(
                          onPressed: () => _roleLogin(admin: true),
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          child: Text('Admin login',
                              style: ts(context, 18, w: FontWeight.w700, color: p.primary)),
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: Text('Staff and admins sign in here to manage lockers.',
                        textAlign: TextAlign.center,
                        style: ts(context, 15, color: p.muted, height: 1.4)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sheet with an ID and password for staff or admin sign-in.
class _RoleSheet extends StatefulWidget {
  const _RoleSheet({required this.admin});
  final bool admin;

  @override
  State<_RoleSheet> createState() => _RoleSheetState();
}

class _RoleSheetState extends State<_RoleSheet> {
  final _key = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (!_key.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final err = widget.admin
        ? await auth.loginAdmin(_id.text, _pw.text)
        : await auth.loginStaff(_id.text, _pw.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop(true); // tells the login screen that sign-in worked
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final role = widget.admin ? 'Admin' : 'Staff';
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$role login', style: ts(context, 24, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              widget.admin
                  ? 'For administrators only. Use the admin ID you were given.'
                  : 'For locker desk staff only. Use the staff ID you were given.',
              style: ts(context, 15, color: p.muted, height: 1.4)),
          const SizedBox(height: 16),
          AppTextField(
            controller: _id,
            label: '$role ID',
            hint: widget.admin ? 'ADMIN-01' : 'STAFF-01',
            textInputAction: TextInputAction.next,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your ${role.toLowerCase()} ID.' : null,
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _pw,
            label: 'Password',
            hint: 'Enter ${role.toLowerCase()} password',
            obscure: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            suffix: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: p.muted),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Enter your password.' : null,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!, style: ts(context, 14, color: p.red, w: FontWeight.w600)),
            ),
          const SizedBox(height: 18),
          PrimaryButton(label: 'Sign in as ${role.toLowerCase()}', loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

/// Sheet that sends a password-reset link to the entered e-mail address.
class _ResetSheet extends StatefulWidget {
  const _ResetSheet();

  @override
  State<_ResetSheet> createState() => _ResetSheetState();
}

class _ResetSheetState extends State<_ResetSheet> {
  final _key = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (!_key.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AuthProvider>().sendResetEmail(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      _sent = err == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reset password', style: ts(context, 24, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Enter your email and we will send you a link to choose a new password.',
              style: ts(context, 15, color: p.muted, height: 1.4)),
          const SizedBox(height: 16),
          AppTextField(
            controller: _email,
            label: 'Email',
            hint: 'lockerfy@items.com',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autovalidate: true,
            onSubmitted: (_) => _send(),
            onChanged: (_) {
              // Changing the address means the earlier "sent" message no longer applies.
              if (_sent) setState(() => _sent = false);
            },
            validator: _emailRule,
          ),
          const SizedBox(height: 14),
          if (_sent) ...[
            InfoBanner(
              bold: 'Check your email. ',
              rest:
                  'If an account exists for ${_email.text.trim()}, a reset link is on its way. It can take a minute and may land in spam.',
            ),
            const SizedBox(height: 14),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error!, style: ts(context, 14, color: p.red, w: FontWeight.w600)),
            ),
          PrimaryButton(label: _sent ? 'Send again' : 'Send reset link', loading: _busy, onPressed: _send),
          if (_sent) ...[
            const SizedBox(height: 12),
            SecondaryButton(label: 'Close', onPressed: () => Navigator.of(context).pop()),
          ],
        ],
      ),
    );
  }
}