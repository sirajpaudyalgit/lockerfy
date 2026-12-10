// Profile tab: account details, settings rows, log out and delete account.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:lockerfy/providers/auth_provider.dart';
import 'package:lockerfy/providers/booking_provider.dart';
import 'package:lockerfy/providers/locker_provider.dart';
import 'package:lockerfy/providers/nav_provider.dart';
import 'package:lockerfy/providers/settings_provider.dart';
import 'package:lockerfy/routes.dart';
import 'package:lockerfy/theme/app_theme.dart';
import 'package:lockerfy/utils/format.dart';
import 'package:lockerfy/widgets/app_buttons.dart';
import 'package:lockerfy/widgets/app_inputs.dart';
import 'package:lockerfy/widgets/app_surfaces.dart';
import 'package:lockerfy/widgets/sheets.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  /// Opens the login screen and clears the navigation history.
  void _toAuth(BuildContext context) {
    context.read<NavProvider>().setTab(0);
    Navigator.of(context).pushNamedAndRemoveUntil(Routes.auth, (r) => false);
  }

  /// Lets the user pick a language. The choice is saved, but the screens stay in English.
  Future<void> _language(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final picked = await showAppSheet<String>(
      context,
      builder: (ctx) {
        final p = ctx.pal;
        final current = ctx.read<SettingsProvider>().language;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Language', style: ts(ctx, 24, w: FontWeight.w800)),
            const SizedBox(height: 12),
            for (final l in const ['English', 'Nepali'])
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 56,
                title: Text(l == 'Nepali' ? 'Nepali (नेपाली)' : l, style: ts(ctx, 17)),
                trailing: l == current ? Icon(Icons.check_circle, color: p.primary) : null,
                onTap: () => Navigator.of(ctx).pop(l),
              ),
          ],
        );
      },
    );
    if (picked == null || !context.mounted) return;
    await settings.setLanguage(picked);
    if (!context.mounted) return;
    toast(context, 'Language saved. Screens stay in English in this demo build.');
  }

  /// Deletes the account after the customer confirms with their password.
  /// Upcoming bookings are cancelled first so that no compartment stays blocked.
  Future<void> _delete(BuildContext context) async {
    final password = await showAppSheet<String>(context, builder: (_) => const _DeleteSheet());
    if (password == null || !context.mounted) return;
    final bookings = context.read<BookingProvider>();
    final lockers = context.read<LockerProvider>();
    final err = await context
        .read<AuthProvider>()
        .deleteAccount(password, () => bookings.cancelAllUpcoming(lockers));
    if (!context.mounted) return;
    if (err != null) {
      toast(context, err);
      return;
    }
    _toAuth(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    final name = auth.displayName;
    final sub = auth.user?.contact ?? '';

    // One row of the settings card. [last] hides the divider under the final row.
    Widget row(String label,
        {String? trailing, bool chevron = true, required VoidCallback onTap, bool last = false}) {
      return Column(
        children: [
          InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 57), // comfortable tap target
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: ts(context, 17))),
                    if (trailing != null) Text(trailing, style: ts(context, 15, color: p.muted)),
                    if (chevron) Icon(Icons.chevron_right, size: 22, color: p.muted),
                  ],
                ),
              ),
            ),
          ),
          if (!last)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(height: 1, color: p.border),
            ),
        ],
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Row(
            children: [
              // Blue circle with the initials of the user's name.
              Container(
                width: 84,
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
                child: Text(initials(name), style: ts(context, 30, w: FontWeight.w800, color: Colors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 24, w: FontWeight.w800)),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 15, color: p.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                row('My bookings', onTap: () => context.read<NavProvider>().setTab(2)),
                row('Saved locations', onTap: () => Navigator.of(context).pushNamed(Routes.saved)),
                row('Notification reminders',
                    trailing: settings.notifications ? 'On' : 'Off',
                    chevron: false,
                    onTap: () => context.read<SettingsProvider>().toggleNotifications()),
                row('Language', trailing: settings.language, onTap: () => _language(context)),
                row('Help and support', onTap: () => Navigator.of(context).pushNamed(Routes.help)),
                row('Send feedback', onTap: () => Navigator.of(context).pushNamed(Routes.feedback)),
                row('Privacy and terms', last: true, onTap: () => Navigator.of(context).pushNamed(Routes.privacy)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SecondaryButton(
            label: 'Log out',
            color: p.red,
            onPressed: () async {
              final ok = await confirmLogout(context);
              if (!ok || !context.mounted) return;
              context.read<AuthProvider>().logout();
              _toAuth(context);
            },
          ),
          Center(
            child: TextButton(
              onPressed: () => _delete(context),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text('Delete account', style: ts(context, 17, w: FontWeight.w600, color: p.red)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet that asks for the password before an account is deleted.
/// Returns the password, or null when the user keeps the account.
class _DeleteSheet extends StatefulWidget {
  const _DeleteSheet();

  @override
  State<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<_DeleteSheet> {
  final _key = GlobalKey<FormState>();
  final _pw = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delete account?', style: ts(context, 26, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
              'Your upcoming bookings will be cancelled and your account removed. This cannot be undone. Enter your password to confirm.',
              style: ts(context, 16, color: p.muted, height: 1.45)),
          const SizedBox(height: 16),
          AppTextField(
            controller: _pw,
            label: 'Password',
            hint: 'Lockerfy@2026',
            obscure: _obscure,
            textInputAction: TextInputAction.done,
            suffix: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: p.muted),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            validator: (v) => (v == null || v.isEmpty) ? 'Enter your password.' : null,
          ),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Keep account', onPressed: () => Navigator.of(context).pop()),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Delete my account',
            color: p.red,
            onPressed: () {
              if (_key.currentState!.validate()) Navigator.of(context).pop(_pw.text);
            },
          ),
        ],
      ),
    );
  }
}