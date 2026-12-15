// =============================================================================
//  core.dart – shared building blocks
//  Colors, formatters and small reusable widgets used by every page.
//  Nothing here knows about Firestore.
// =============================================================================

import 'package:flutter/material.dart';

const String kImg = 'assets/Images/'; // same images folder as the customer app

const Color kBg = Color(0xFFF4F5F7);
const Color kInk = Color(0xFF111111);
const Color kMuted = Color(0xFF6B7280);
const Color kLine = Color(0xFFE5E7EB);
const Color kGreen = Color(0xFF16A34A);
const Color kAmber = Color(0xFFD97706);
const Color kRed = Color(0xFFDC2626);
const Color kBlue = Color(0xFF2563EB);

Color wh(double o) => Color.fromRGBO(255, 255, 255, o);
Color bk(double o) => Color.fromRGBO(0, 0, 0, o);

/// 12500 -> "$ 12,500"
String money(num v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '\$ $b';
}

const kMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const kDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String fmtDate(DateTime d) => '${kDays[d.weekday - 1]}, ${d.day} ${kMonths[d.month - 1]} ${d.year}';
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Image from the web (Cloudinary URL) or from assets when it is a file name.
Widget adminImage(String file, {BoxFit fit = BoxFit.cover}) {
  Widget err(BuildContext c, Object e, StackTrace? s) => Container(
        color: const Color(0xFFE5E7EB),
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey),
      );
  if (file.startsWith('http')) return Image.network(file, fit: fit, errorBuilder: err);
  return Image.asset('$kImg$file', fit: fit, errorBuilder: err);
}

/// White rounded card used everywhere.
class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      elevation: 0,
      shadowColor: bk(0.06),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kLine),
            boxShadow: [BoxShadow(color: bk(0.04), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Small coloured status pill.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, this.color, {super.key});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
      ]),
    );
  }
}

/// Round avatar: one of a1–a4 or initials.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 42, this.image = -1});
  final String name;
  final double size;
  final int image; // -1 = initials
  @override
  Widget build(BuildContext context) {
    final initials = name.trim().split(' ').where((e) => e.isNotEmpty).take(2).map((e) => e[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFFEDEDED), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
      child: image >= 0
          ? adminImage('a${image + 1}.jpg')
          : Text(initials, style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: kInk)),
    );
  }
}

InputDecoration fieldDec(String label, {IconData? icon, String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 20, color: kMuted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: kMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black, width: 1.4)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kRed)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kRed, width: 1.4)),
    );

ButtonStyle blackBtn({EdgeInsets? padding}) => ElevatedButton.styleFrom(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
    );

void snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      width: 420,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Text(text),
    ));
}

Future<bool> confirm(BuildContext context, String title, String text, {String yes = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      content: Text(text, style: const TextStyle(color: kMuted, height: 1.5)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes, style: TextStyle(color: danger ? kRed : kInk, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
  return r == true;
}

/// Placeholder for the phone call button.
void callPlaceholder(BuildContext context, String name, String phone) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Call customer', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Avatar(name, size: 64),
        const SizedBox(height: 12),
        Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        Text(phone, style: const TextStyle(color: kMuted)),
        const SizedBox(height: 12),
        const Text('Placeholder: a real call will be added later.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12.5)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ),
  );
}

/// Centers page content and limits its width on very wide screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1320), child: child),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, this.subtitle, {super.key, this.trailing});
  final String title, subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: kInk)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: kMuted)),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.options, required this.value, required this.onChanged});
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: o == value ? Colors.black : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: o == value ? Colors.black : kLine),
                ),
                child: Text(o, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: o == value ? Colors.white : kMuted)),
              ),
            ),
          ),
      ]),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
        prefixIcon: const Icon(Icons.search, color: kMuted),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kLine)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: kLine)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black, width: 1.4)),
      ),
    );
  }
}

class EmptyBox extends StatelessWidget {
  const EmptyBox(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(children: [
          Icon(icon, size: 44, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(color: kMuted)),
        ]),
      ),
    );
  }
}

/// Growth in percent as text: "+12%", "-3%", "0%".
String pct(num now, num before) {
  if (before == 0) return now == 0 ? '0%' : '+100%';
  final v = ((now - before) / before * 100).round();
  return '${v >= 0 ? '+' : ''}$v%';
}
