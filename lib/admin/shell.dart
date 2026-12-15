// =============================================================================
//  shell.dart – admin login, sidebar, top bar and page switching
// =============================================================================

import 'package:flutter/material.dart';

import 'pages/bookings_page.dart';
import 'pages/account_pages.dart';
import 'brain.dart';
import 'pages/customers_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/properties_page.dart';
import 'store.dart';

import '../customer/core/app_state.dart';
import '../main.dart';

// ---------------------------------------------------------------------------
// Admin login
// ---------------------------------------------------------------------------
class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});
  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true, _loading = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await store.login(_user.text, _pass.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    }
  }

  Widget _form_() {
    return Form(
      key: _form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(18)),
          child: ClipRRect(borderRadius: BorderRadius.circular(18), child: adminImage('logowb.jpg')),
        ),
        const SizedBox(height: 26),
        const Text('Admin sign in', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1)),
        const SizedBox(height: 6),
        const Text('Manage properties, bookings and customers.', style: TextStyle(color: kMuted)),
        const SizedBox(height: 30),
        TextFormField(
          controller: _user,
          textInputAction: TextInputAction.next,
          decoration: fieldDec('Username', icon: Icons.person_outline),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _pass,
          obscureText: _hide,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _login(),
          decoration: fieldDec('Password', icon: Icons.lock_outline).copyWith(
            suffixIcon: IconButton(
              icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: kMuted),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
          validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
        ),
        if (_error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.error_outline, color: kRed, size: 19),
              const SizedBox(width: 8),
              Text(_error!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
            ]),
          ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            style: blackBtn(),
            onPressed: _loading ? null : _login,
            child: _loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : const Text('Login'),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 900;
        final form = Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: _form_()),
          ),
        );
        if (!wide) return form;
        return Row(children: [
          Expanded(
            flex: 6,
            child: Stack(fit: StackFit.expand, children: [
              adminImage('pic5.png'),
              DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bk(0.25), bk(0.8)])),
              ),
              Padding(
                padding: const EdgeInsets.all(56),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('LUXORA', style: TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  const Text('Run your real estate\nbusiness with elegance.', style: TextStyle(color: Colors.white, fontSize: 44, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -1.2)),
                  const SizedBox(height: 14),
                  Text('Admin console for listings, bookings and customers.', style: TextStyle(color: wh(0.8), fontSize: 16)),
                ]),
              ),
            ]),
          ),
          Expanded(flex: 5, child: form),
        ]);
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Shell: sidebar + top bar + page area
// ---------------------------------------------------------------------------
const List<(IconData, String)> kAdminNav = [
  (Icons.dashboard_outlined, 'Dashboard'),
  (Icons.apartment_outlined, 'Properties'),
  (Icons.event_available_outlined, 'Bookings'),
  (Icons.groups_outlined, 'Customers'),
  (Icons.person_outline, 'Profile'),
  (Icons.settings_outlined, 'Settings'),
];

Future<void> adminLogout(BuildContext context) async {
  if (await confirm(context, 'Log out?', 'You will return to the app.', yes: 'Logout', danger: true)) {
    store.logout();
    appState.go(0); // resets customer bottom nav to HomeTab
    if (!context.mounted) return;

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppShell()),
      (route) => false,
    );
  }
}

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  Widget _page(int i) => switch (i) {
        0 => const DashboardPage(),
        1 => const PropertiesPage(),
        2 => const BookingsPage(),
        3 => const CustomersPage(),
        4 => const AdminProfilePage(),
        _ => const SettingsPage(),
      };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final narrow = c.maxWidth < 700;
      final collapsed = c.maxWidth >= 700 && c.maxWidth < 1050;
      return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return Scaffold(
            backgroundColor: kBg,
            drawer: narrow
                ? Drawer(
                    width: 290,
                    backgroundColor: Colors.black,
                    child: AdminSidebar(collapsed: false, onPicked: () => Navigator.of(context).pop()),
                  )
                : null,
            floatingActionButton: store.page == 1
                ? FloatingActionButton.extended(
                    onPressed: () => openPropertyForm(context),
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Property', style: TextStyle(fontWeight: FontWeight.w800)),
                  )
                : null,
            body: Row(children: [
              if (!narrow) AdminSidebar(collapsed: collapsed),
              Expanded(
                child: Column(children: [
                  _TopBar(narrow: narrow),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(anim), child: child),
                      ),
                      child: KeyedSubtree(key: ValueKey(store.page), child: _page(store.page)),
                    ),
                  ),
                ]),
              ),
            ]),
          );
        },
      );
    });
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.narrow});
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(color: kBg),
      child: Row(children: [
        if (narrow)
          Builder(
            builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded), onPressed: () => Scaffold.of(ctx).openDrawer()),
          ),
        Text(kAdminNav[store.page].$2, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Spacer(),
        GestureDetector(
          onTap: () => store.go(4),
          child: Row(children: [
            Avatar(store.adminName, size: 44, image: store.adminAvatar),
            if (!narrow) ...[
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(store.adminName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                Text(store.adminRole, style: const TextStyle(color: kMuted, fontSize: 12)),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }
}

class AdminSidebar extends StatelessWidget {
  const AdminSidebar({super.key, required this.collapsed, this.onPicked});
  final bool collapsed;
  final VoidCallback? onPicked;

  Widget _item(BuildContext context, {required IconData icon, required String label, required bool selected, required VoidCallback onTap, bool danger = false}) {
    final fg = selected ? Colors.black : (danger ? const Color(0xFFFCA5A5) : wh(0.72));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Tooltip(
        message: collapsed ? label : '',
        child: Material(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              height: 50,
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 16),
              child: Row(mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                Icon(icon, size: 22, color: fg),
                if (!collapsed) ...[
                  const SizedBox(width: 14),
                  Expanded(child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14.5))),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: collapsed ? 88 : 270,
          color: Colors.black,
          padding: EdgeInsets.fromLTRB(collapsed ? 12 : 18, 28, collapsed ? 12 : 18, 18),
          child: SafeArea(
            child: Column(children: [
              Row(mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                ClipOval(child: SizedBox(width: 42, height: 42, child: adminImage('logowb.jpg'))),
                if (!collapsed) ...[
                  const SizedBox(width: 12),
                  const Text('LUXORA', style: TextStyle(color: Colors.white, fontSize: 19, letterSpacing: 3, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: wh(0.14), borderRadius: BorderRadius.circular(8)),
                    child: Text('ADMIN', style: TextStyle(color: wh(0.8), fontSize: 9.5, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              const SizedBox(height: 34),
              Expanded(
                child: ListView(children: [
                  for (var i = 0; i < kAdminNav.length; i++)
                    _item(
                      context,
                      icon: kAdminNav[i].$1,
                      label: kAdminNav[i].$2,
                      selected: store.page == i,
                                      onTap: () {
                        store.go(i);
                        onPicked?.call();
                      },
                    ),
                ]),
              ),
              if (!collapsed)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: wh(0.08), borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Avatar(store.adminName, size: 40, image: store.adminAvatar),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(store.adminName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                        Text(store.adminEmail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: wh(0.55), fontSize: 11.5)),
                      ]),
                    ),
                  ]),
                ),
              _item(context, icon: Icons.logout_rounded, label: 'Logout', selected: false, danger: true, onTap: () => adminLogout(context)),
            ]),
          ),
        );
      },
    );
  }
}
