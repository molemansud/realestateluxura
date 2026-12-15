// =============================================================================
//  account_tab.dart – the Account tab and its sub pages
//  Account tab (guest / logged in), edit profile, notifications.
// =============================================================================

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../pages/auth_pages.dart';
import '../pages/booking_pages.dart';
import '../core/core.dart';
import '../model/models.dart';

/// Profile photo: one of the a1–a4 pictures, or the initials.
class UserAvatar extends StatelessWidget {
  const UserAvatar(this.user, {super.key, this.size = 64, this.avatar});
  final UserAccount? user;
  final double size;
  final int? avatar; // override (used by the avatar picker)

  @override
  Widget build(BuildContext context) {
    final a = avatar ?? user?.avatar ?? -1;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: wh(0.35), width: 2),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: a >= 0
          ? appImage('a${a + 1}.jpg', width: size, height: size)
          : Text(
              (user?.initials.isNotEmpty ?? false) ? user!.initials : 'L',
              style: TextStyle(
                  fontSize: size * 0.34, fontWeight: FontWeight.w800, color: kInk),
            ),
    );
  }
}

class AccountTab extends StatelessWidget {
  const AccountTab({super.key});

  /// Opens [open] only after the user is logged in.
  Future<void> _gated(BuildContext context, String message, VoidCallback open) async {
    final ok = await requireLogin(context, message: message);
    if (ok && context.mounted) open();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final logged = appState.isLoggedIn;
            final bookings = appState.myBookings;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
              children: [
                const Text('Account',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: kInk)),
                const SizedBox(height: 18),
                logged ? const _ProfileHero() : const _GuestHero(),
                const SizedBox(height: 20),

                // ---- main features (My Bookings comes first) ----
                _SettingsGroup(children: [
                  _SettingTile(
                    icon: Icons.event_available_outlined,
                    title: 'My Bookings',
                    subtitle: logged
                        ? '${bookings.length} ${bookings.length == 1 ? 'visit' : 'visits'}'
                        : 'Log in to see your visits',
                    locked: !logged,
                    onTap: () => _gated(
                        context,
                        'Please log in or create an account to view your bookings.',
                        () => pushPage(context, const BookingsPage())),
                  ),
                  _SettingTile(
                    icon: Icons.favorite_border,
                    title: 'My Favorites',
                    subtitle: '${appState.favoriteCount} saved',
                    onTap: () => appState.go(2),
                  ),
                ]),
                const SizedBox(height: 14),
                _SettingsGroup(children: [
                  if (logged)
                    _SettingTile(
                      icon: Icons.person_outline,
                      title: 'Edit Profile',
                      subtitle: 'Name, phone and photo',
                      onTap: () => pushPage(context, const EditProfilePage()),
                    ),
                  _SettingTile(
                    icon: Icons.notifications_none,
                    title: 'Notifications',
                    subtitle: logged
                        ? (appState.notifications ? 'On' : 'Off')
                        : 'Log in to manage alerts',
                    locked: !logged,
                    onTap: () => _gated(
                        context,
                        'Please log in or create an account to manage notifications.',
                        () => pushPage(context, const NotificationsPage())),
                  ),
                  _SettingTile(
                    icon: Icons.info_outline,
                    title: 'About Luxora',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'LUXORA',
                      applicationVersion: '1.0.0',
                      children: const [
                        Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                              'Redefining premium real estate experiences with elegance, precision, and timeless value.'),
                        ),
                      ],
                    ),
                  ),
                ]),
                if (logged) ...[
                  const SizedBox(height: 14),
                  _SettingsGroup(children: [
                    _SettingTile(
                      icon: Icons.logout,
                      title: 'Log Out',
                      danger: true,
                      onTap: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            title: const Text('Log out?'),
                            content: const Text(
                                'You can log back in at any time with your email and password.'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel')),
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Log Out',
                                      style: TextStyle(color: Colors.redAccent))),
                            ],
                          ),
                        );
                        if (ok == true) {
                          appState.logout();
                          if (context.mounted) showSnack(context, 'You are logged out');
                        }
                      },
                    ),
                  ]),
                ],
                const SizedBox(height: 24),
                const Center(
                  child: Text('LUXORA  •  Version 1.0.0',
                      style: TextStyle(color: kMuted, fontSize: 12.5)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Guest header: welcome text + Log In / Create Account
// ---------------------------------------------------------------------------
class _GuestHero extends StatelessWidget {
  const _GuestHero();

  Widget _benefit(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: wh(0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 19, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: TextStyle(color: wh(0.88), fontSize: 14, height: 1.3)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Stack(
        children: [
          Positioned.fill(child: appImage('pic5.png')),
          Positioned.fill(child: Container(color: bk(0.82))),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipOval(child: appImage('logowb.jpg', width: 46, height: 46)),
                    const SizedBox(width: 12),
                    const Text('LUXORA',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 22),
                const Text('Welcome to Luxora',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6)),
                const SizedBox(height: 10),
                Text(
                  'Create a free account to unlock the full experience and get closer to your next home.',
                  style: TextStyle(color: wh(0.75), height: 1.55),
                ),
                const SizedBox(height: 20),
                _benefit(Icons.event_available_outlined, 'Book private property visits in seconds'),
                _benefit(Icons.favorite_border, 'Save the homes you love'),
                _benefit(Icons.notifications_none, 'Get updates on bookings and new listings'),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () => pushPage(context, const LoginPage()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999)),
                      textStyle:
                          const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Log In'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => pushPage(context, const RegisterPage()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: wh(0.6), width: 1.3),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999)),
                      textStyle:
                          const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Create Account'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Logged-in header: photo, name, email, phone + quick stats
// ---------------------------------------------------------------------------
class _ProfileHero extends StatelessWidget {
  const _ProfileHero();

  @override
  Widget build(BuildContext context) {
    final u = appState.user!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: bk(0.18), blurRadius: 24, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              UserAvatar(u, size: 70),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    _line(Icons.mail_outline, u.email),
                    const SizedBox(height: 3),
                    _line(Icons.phone_outlined, u.phone.isEmpty ? '—' : u.phone),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _MiniStat('${appState.myBookings.length}', 'Bookings'),
              const SizedBox(width: 10),
              _MiniStat('${appState.favoriteCount}', 'Favorites'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(IconData i, String t) => Row(
        children: [
          Icon(i, size: 14, color: wh(0.6)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: wh(0.7), fontSize: 13)),
          ),
        ],
      );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 62,
        decoration: BoxDecoration(
            color: wh(0.12), borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            Text(label, style: TextStyle(color: wh(0.65), fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.danger = false,
    this.locked = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool danger, locked;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Colors.redAccent : kInk;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      leading: Container(
        width: 42,
        height: 42,
        decoration:
            BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, size: 21, color: color),
      ),
      title: Text(title,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: color)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: kMuted)),
      trailing: Icon(locked ? Icons.lock_outline : Icons.chevron_right,
          size: locked ? 19 : 24, color: kMuted),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit profile
// ---------------------------------------------------------------------------
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: appState.name);
  late final _email = TextEditingController(text: appState.email);
  late final _phone = TextEditingController(text: appState.phone);
  late int _avatar = appState.user?.avatar ?? -1;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool _busy = false;

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false) || _busy) return;
    setState(() => _busy = true);
    final err = await appState.updateProfile(
        name: _name.text, email: _email.text, phone: _phone.text, avatar: _avatar);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: const Text('Profile updated ✓'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final u = appState.user;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: kBg,
        title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(child: UserAvatar(u, size: 96, avatar: _avatar)),
          const SizedBox(height: 16),
          SizedBox(
            height: 62,
            child: ListView(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              children: [
                for (final a in [-1, 0, 1, 2, 3])
                  GestureDetector(
                    onTap: () => setState(() => _avatar = a),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: a == _avatar ? Colors.black : Colors.transparent,
                            width: 2),
                      ),
                      child: UserAvatar(u, size: 50, avatar: a),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(26)),
            child: Form(
              key: _form,
              child: Column(
                children: [
                  AuthField(
                    controller: _name,
                    hint: 'Full name',
                    icon: Icons.person_outline,
                    capitalization: TextCapitalization.words,
                    validator: validateRequired,
                  ),
                  const SizedBox(height: 14),
                  AuthField(
                    controller: _email,
                    hint: 'Email address',
                    icon: Icons.mail_outline,
                    keyboard: TextInputType.emailAddress,
                    validator: validateEmail,
                  ),
                  const SizedBox(height: 14),
                  AuthField(
                    controller: _phone,
                    hint: 'Phone number',
                    icon: Icons.phone_outlined,
                    keyboard: TextInputType.phone,
                    action: TextInputAction.done,
                    validator: validateRequired,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.redAccent)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 56,
            child: ElevatedButton(
                style: blackButton(), onPressed: _save, child: const Text('Save changes')),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Notifications (written by the admin app into the `notifications` collection)
// ---------------------------------------------------------------------------
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void dispose() {
    appState.markNotificationsRead(); // everything was seen
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: kBg,
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final items = appState.notificationItems;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(22)),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Push notifications',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Booking updates and new listings',
                      style: TextStyle(fontSize: 12.5, color: kMuted)),
                  value: appState.notifications,
                  activeColor: Colors.black,
                  onChanged: appState.setNotifications,
                ),
              ),
              const SizedBox(height: 18),
              const Text('Recent',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text('No notifications yet',
                        style: TextStyle(color: kMuted)),
                  ),
                ),
              for (final n in items)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: kBg, borderRadius: BorderRadius.circular(14)),
                        child: Icon(n.icon, size: 22, color: kInk),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(n.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15)),
                                ),
                                if (!n.read)
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: const BoxDecoration(
                                        color: Colors.redAccent,
                                        shape: BoxShape.circle),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(n.body,
                                style: const TextStyle(
                                    color: kMuted, height: 1.45, fontSize: 13.5)),
                            const SizedBox(height: 6),
                            Text(timeAgo(n.createdAt),
                                style:
                                    const TextStyle(color: kMuted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
