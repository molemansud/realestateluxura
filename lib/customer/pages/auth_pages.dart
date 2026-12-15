// =============================================================================
//  auth_pages.dart – login, register and the "account required" gate
//  Accounts live in the Firestore `users` collection (see AppState).
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/core.dart';
import '/admin/shell.dart' as admin_shell;
import '/admin/store.dart' as admin_store;

// ---------------------------------------------------------------------------
// Auth gate: call this before any feature that needs an account.
// Returns true when the user is (or just became) logged in.
// ---------------------------------------------------------------------------
Future<bool> requireLogin(BuildContext context,
    {String message = 'Please log in or create an account to continue.'}) async {
  if (appState.isLoggedIn) return true;
  final choice = await showDialog<String>(
    context: context,
    builder: (_) => AuthRequiredDialog(message: message),
  );
  if (choice == null || !context.mounted) return false;
  final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => choice == 'login' ? const LoginPage() : const RegisterPage(),
  ));
  return ok == true && appState.isLoggedIn;
}

class AuthRequiredDialog extends StatelessWidget {
  const AuthRequiredDialog({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                  color: Colors.black, shape: BoxShape.circle),
              child: const Icon(Icons.lock_outline, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 18),
            const Text('Account required',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, height: 1.5)),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: blackButton(),
                onPressed: () => Navigator.pop(context, 'login'),
                child: const Text('Log In'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black, width: 1.3),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                  textStyle:
                      const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                onPressed: () => Navigator.pop(context, 'register'),
                child: const Text('Create Account'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: kMuted)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Login + Register screens
// ---------------------------------------------------------------------------

/// Text field used on all auth/profile forms (with show/hide password).
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboard,
    this.password = false,
    this.validator,
    this.action = TextInputAction.next,
    this.onSubmitted,
    this.capitalization = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboard;
  final bool password;
  final String? Function(String?)? validator;
  final TextInputAction action;
  final void Function(String)? onSubmitted;
  final TextCapitalization capitalization;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboard,
      obscureText: widget.password && _hide,
      textInputAction: widget.action,
      textCapitalization: widget.capitalization,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      decoration: inputDec(widget.hint, widget.icon).copyWith(
        suffixIcon: widget.password
            ? IconButton(
                icon: Icon(
                    _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: kMuted),
                onPressed: () => setState(() => _hide = !_hide),
              )
            : null,
      ),
    );
  }
}

String? validateRequired(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Required' : null;

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'Required';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
      ? null
      : 'Enter a valid email';
}

/// Page frame shared by Login and Register: photo header + white sheet.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold(
      {super.key, required this.title, required this.subtitle, required this.child});
  final String title, subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 330,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  appImage('pic5.png'),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [bk(0.45), bk(0.85)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(26, top + 70, 26, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipOval(child: appImage('logowb.jpg', width: 46, height: 46)),
                        const SizedBox(height: 14),
                        Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8)),
                        const SizedBox(height: 4),
                        Text(subtitle,
                            style: TextStyle(color: wh(0.75), fontSize: 14.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              top: 250,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 30),
                  child: child,
                ),
              ),
            ),
            Positioned(
              top: top + 8,
              left: 16,
              child: CircleBtn(
                icon: Icons.arrow_back_ios_new,
                onTap: () => Navigator.of(context).maybePop(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showForgotPassword(BuildContext context) async {
  final c = TextEditingController();
  final sent = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      title: const Text('Reset password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Enter your email and we will send you a reset link (demo).',
              style: TextStyle(color: kMuted, height: 1.5)),
          const SizedBox(height: 14),
          TextField(
              controller: c,
              keyboardType: TextInputType.emailAddress,
              decoration: inputDec('Email address', Icons.mail_outline)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send link')),
      ],
    ),
  );
  if (sent == true && context.mounted) {
    await appState.resetPassword(c.text); // nothing is really sent yet
    if (context.mounted) {
      showSnack(context, 'If this email has an account, a reset link was sent.');
    }
  }
  c.dispose();
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

















class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _remember = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

Future<void> _login() async {
  if (!(_form.currentState?.validate() ?? false)) return;

  setState(() {
    _loading = true;
    _error = null;
  });

  final id = _email.text.trim();

  // 1) Admin login (username)
  if (!id.contains('@')) {
    try {
      if (await admin_store.store.tryAdminLogin(id, _pass.text)) {
        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const admin_shell.AdminShell(),
          ),
          (route) => false,
        );
        return;
      }
    } catch (_) {
      // Not an admin, continue as customer.
    }
  }

  // 2) Customer login (email)
  final err = await appState.login(
    _email.text,
    _pass.text,
    remember: _remember,
  );

  if (!mounted) return;

  if (err != null) {
    setState(() {
      _loading = false;
      _error = err;
    });
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  final first = appState.user?.firstName ?? '';

  Navigator.of(context).pop(true);

  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      content: Text('Welcome back, $first!'),
    ),
  );
}

  Future<void> _create() async {
    final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const RegisterPage(fromLogin: true)));
    if (ok == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Log in to continue to Luxora',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthField(
  controller: _email,
  hint: 'Email or username',
  icon: Icons.mail_outline,
  keyboard: TextInputType.emailAddress,
  validator: validateRequired,
),
            const SizedBox(height: 14),
            AuthField(
              controller: _pass,
              hint: 'Password',
              icon: Icons.lock_outline,
              password: true,
              action: TextInputAction.done,
              onSubmitted: (_) => _login(),
              validator: validateRequired,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Checkbox(
                    value: _remember,
                    activeColor: Colors.black,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                    onChanged: (v) => setState(() => _remember = v ?? true),
                  ),
                ),
                const SizedBox(width: 6),
                const Text('Remember me', style: TextStyle(fontSize: 13.5)),
                const Spacer(),
                TextButton(
                  onPressed: () => showForgotPassword(context),
                  child: const Text('Forgot password?',
                      style: TextStyle(
                          color: kInk, fontWeight: FontWeight.w700, fontSize: 13.5)),
                ),
              ],
            ),
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12, top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFF991B1B), fontSize: 13)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: blackButton(),
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('Log In'),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: const [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or', style: TextStyle(color: kMuted)),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            const GoogleSignInButton(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton(
                onPressed: _create,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black, width: 1.3),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                  textStyle:
                      const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                child: const Text('Create Account'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Continue as Guest',
                    style: TextStyle(
                        color: kMuted, fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

























class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.fromLogin = false});

  /// true when opened from the Login page (so "Log in" just goes back)
  final bool fromLogin;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await appState.register(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      password: _pass.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final first = appState.user?.firstName ?? '';
    Navigator.of(context).pop(true);
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Text('Account created. Welcome to Luxora, $first!'),
    ));
  }

  Future<void> _toLogin() async {
    if (widget.fromLogin) {
      Navigator.of(context).pop(false);
      return;
    }
    final ok = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
    if (ok == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Create account',
      subtitle: 'Join Luxora in less than a minute',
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
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                return v.replaceAll(RegExp(r'[^0-9]'), '').length >= 7
                    ? null
                    : 'Enter a valid phone number';
              },
            ),
            const SizedBox(height: 14),
            AuthField(
              controller: _pass,
              hint: 'Password',
              icon: Icons.lock_outline,
              password: true,
              validator: (v) =>
                  (v == null || v.length < 6) ? 'At least 6 characters' : null,
            ),
            const SizedBox(height: 14),
            AuthField(
              controller: _confirm,
              hint: 'Confirm password',
              icon: Icons.lock_reset,
              password: true,
              action: TextInputAction.done,
              onSubmitted: (_) => _register(),
              validator: (v) => v != _pass.text ? 'Passwords do not match' : null,
            ),
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14)),
                child: Text(_error!,
                    style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
              ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: blackButton(),
                onPressed: _loading ? null : _register,
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('Register'),
              ),
            ),
            const SizedBox(height: 12),
            const GoogleSignInButton(),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Already have an account?',
                    style: TextStyle(color: kMuted)),
                TextButton(
                  onPressed: _toLogin,
                  child: const Text('Log in',
                      style: TextStyle(color: kInk, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// "Continue with Google" button (used on the Login and Register pages).
// The Google "G" picture is assets/Images/gicon.png  (change the name below
// if your file has another extension, e.g. gicon.jpg).
// ---------------------------------------------------------------------------
const String kGoogleIconFile = 'gicon.png';

class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key});

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    final err = await appState.loginWithGoogle();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (err != null) {
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final first = appState.user?.firstName ?? '';
    Navigator.of(context).pop(true);
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Text('Welcome, $first!'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: _busy ? null : _go,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFDADCE0), width: 1.3),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    '${kImg}$kGoogleIconFile',
                    width: 22,
                    height: 22,
                    errorBuilder: (c, e, s) => const Text('G',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF4285F4))),
                  ),
                  const SizedBox(width: 10),
                  const Text('Continue with Google'),
                ],
              ),
      ),
    );
  }
}