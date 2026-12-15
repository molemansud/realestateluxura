// =============================================================================
//  account_pages.dart – admin profile and settings
// =============================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '/admin/core.dart';
import '/admin/shell.dart';
import '/admin/store.dart';
import '/admin/dev/demo_seeder.dart'; // DEMO ONLY – remove before release

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({super.key});
  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: store.adminName);
  late final _email = TextEditingController(text: store.adminEmail);
  late final _phone = TextEditingController(text: store.adminPhone);
  late int _avatar = store.adminAvatar;
  bool _editing = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await store.updateProfile(name: _name.text.trim(), email: _email.text.trim(), phone: _phone.text.trim(), avatar: _avatar);
    if (!mounted) return;
    setState(() => _editing = false);
    snack(context, 'Profile updated ✓');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
      children: [
        PageBody(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                PageTitle('Profile', 'Your administrator account',
                    trailing: _editing
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            TextButton(
                              onPressed: () => setState(() {
                                _editing = false;
                                _name.text = store.adminName;
                                _email.text = store.adminEmail;
                                _phone.text = store.adminPhone;
                                _avatar = store.adminAvatar;
                              }),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton(onPressed: _save, style: blackBtn(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)), child: const Text('Save')),
                          ])
                        : OutlinedButton.icon(
                            onPressed: () => setState(() => _editing = true),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Edit'),
                            style: OutlinedButton.styleFrom(foregroundColor: kInk, backgroundColor: Colors.white, side: const BorderSide(color: kLine), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontWeight: FontWeight.w700)),
                          )),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(28)),
                  child: Row(children: [
                    Avatar(_name.text.isEmpty ? store.adminName : _name.text, size: 80, image: _avatar),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(store.adminName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(store.adminRole, style: TextStyle(color: wh(0.65))),
                        const SizedBox(height: 4),
                        Text('Username: ${store.adminUser}', style: TextStyle(color: wh(0.5), fontSize: 12.5)),
                      ]),
                    ),
                  ]),
                ),
                if (_editing) ...[
                  const SizedBox(height: 16),
                  AdminCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Profile photo', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Row(children: [
                        for (final a in [-1, 0, 1, 2, 3])
                          GestureDetector(
                            onTap: () => setState(() => _avatar = a),
                            child: Container(
                              margin: const EdgeInsets.only(right: 10),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: a == _avatar ? Colors.black : Colors.transparent, width: 2)),
                              child: Avatar(store.adminName, size: 48, image: a),
                            ),
                          ),
                      ]),
                    ]),
                  ),
                ],
                const SizedBox(height: 16),
                AdminCard(
                  child: Form(
                    key: _form,
                    child: Column(children: [
                      TextFormField(controller: _name, enabled: _editing, decoration: fieldDec('Full name', icon: Icons.person_outline), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null, onChanged: (_) => setState(() {})),
                      const SizedBox(height: 14),
                      TextFormField(controller: _email, enabled: _editing, keyboardType: TextInputType.emailAddress, decoration: fieldDec('Email', icon: Icons.mail_outline), validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
                      const SizedBox(height: 14),
                      TextFormField(controller: _phone, enabled: _editing, keyboardType: TextInputType.phone, decoration: fieldDec('Phone', icon: Icons.phone_outlined), validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null),
                      const SizedBox(height: 14),
                      TextFormField(initialValue: store.adminRole, enabled: false, decoration: fieldDec('Role', icon: Icons.verified_user_outlined)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Widget _tile({required IconData icon, required String title, String? subtitle, Widget? trailing, VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14)), child: Icon(icon, size: 21, color: kInk)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(color: kMuted, fontSize: 12.5)),
      trailing: trailing ?? (onTap != null ? const Icon(Icons.chevron_right, color: kMuted) : null),
    );
  }

  Future<void> _demo(BuildContext context, {required bool clear}) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(clear ? 'Removing demo data…' : 'Adding demo data…')));
    String msg;
    try {
      final seeder = DemoSeeder(FirebaseFirestore.instance);
      msg = clear ? await seeder.clear() : await seeder.run();
    } catch (e) {
      msg = 'Failed: $e';
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
        children: [
          PageBody(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const PageTitle('Settings', 'Preferences (placeholders for now)'),
                  AdminCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(children: [
                      _tile(icon: Icons.notifications_none, title: 'Notifications', subtitle: 'Alerts for new bookings', trailing: Switch(value: store.notifications, activeColor: Colors.black, onChanged: (v) => store.setSetting(notif: v))),
                      const Divider(height: 1, color: kLine),
                      _tile(icon: Icons.mail_outline, title: 'Email alerts', subtitle: 'Daily summary by email', trailing: Switch(value: store.emailAlerts, activeColor: Colors.black, onChanged: (v) => store.setSetting(mail: v))),
                      const Divider(height: 1, color: kLine),
                      _tile(icon: Icons.dark_mode_outlined, title: 'Dark Mode', subtitle: 'Placeholder – theme switching comes later', trailing: Switch(value: store.darkMode, activeColor: Colors.black, onChanged: (v) => store.setSetting(dark: v))),
                      const Divider(height: 1, color: kLine),
                      _tile(
                        icon: Icons.language,
                        title: 'Language',
                        subtitle: store.language,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) => store.setSetting(lang: v),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'English', child: Text('English')),
                            PopupMenuItem(value: 'العربية', child: Text('العربية (Arabic)')),
                            PopupMenuItem(value: 'Italiano', child: Text('Italiano')),
                          ],
                          child: const Icon(Icons.unfold_more, color: kMuted),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  AdminCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(children: [
                      _tile(icon: Icons.lock_outline, title: 'Change password', subtitle: 'Placeholder', onTap: () => snack(context, 'Password change will be added with the real backend')),
                      const Divider(height: 1, color: kLine),
                      _tile(
                        icon: Icons.info_outline,
                        title: 'About',
                        subtitle: 'Luxora Admin  •  Version 1.0.0',
                        onTap: () => showAboutDialog(
                          context: context,
                          applicationName: 'LUXORA Admin',
                          applicationVersion: '1.0.0',
                          children: const [Padding(padding: EdgeInsets.only(top: 12), child: Text('Admin console for the Luxora real estate app.'))],
                        ),
                      ),
                      const Divider(height: 1, color: kLine),
                      // ---- DEMO DATA (remove before release) ----
                      _tile(icon: Icons.science_outlined, title: 'Add demo data', subtitle: 'Customers, bookings, notifications', onTap: () => _demo(context, clear: false)),
                      const Divider(height: 1, color: kLine),
                      _tile(icon: Icons.delete_sweep_outlined, title: 'Remove demo data', subtitle: 'Deletes only documents marked demo', onTap: () => _demo(context, clear: true)),
                      const Divider(height: 1, color: kLine),
                      _tile(icon: Icons.logout, title: 'Logout', onTap: () => adminLogout(context)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
