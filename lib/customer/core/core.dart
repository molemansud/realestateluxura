// =============================================================================
//  core.dart – shared building blocks
//  Colors, text styles, formatters and small reusable widgets that every
//  screen uses. Nothing here knows about Firestore.
// =============================================================================

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Same folders as the website. Change here if your folders are named differently.
const String kImg = 'assets/Images/';
const String kVid = 'assets/Videos/';

const Color kBg = Color(0xFFF5F5F3);
const Color kInk = Color(0xFF111111);
const Color kMuted = Color(0xFF6B6B6B);

Color wh(double o) => Color.fromRGBO(255, 255, 255, o);
Color bk(double o) => Color.fromRGBO(0, 0, 0, o);

const TextStyle kSerifItalic = TextStyle(
  fontStyle: FontStyle.italic,
  fontFamily: 'Georgia',
  fontFamilyFallback: ['Times New Roman', 'serif'],
);
const TextStyle kSerif = TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: ['Times New Roman', 'serif'],
);

/// Image from the web (Cloudinary URL) or from assets when it is a file name.
Widget appImage(String file,
    {BoxFit fit = BoxFit.cover, double? width, double? height}) {
  Widget err(BuildContext c, Object e, StackTrace? s) => Container(
        color: const Color(0xFFE0E0E0),
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey),
      );
  if (file.startsWith('http')) {
    return Image.network(file,
        fit: fit, width: width, height: height, errorBuilder: err);
  }
  return Image.asset('$kImg$file',
      fit: fit, width: width, height: height, errorBuilder: err);
}

/// Looping muted video from assets. Plays only while [play] is true.
class LoopVideo extends StatefulWidget {
  const LoopVideo(this.file, {super.key, this.play = true});
  final String file;
  final bool play;

  @override
  State<LoopVideo> createState() => _LoopVideoState();
}

class _LoopVideoState extends State<LoopVideo> {
  VideoPlayerController? _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.play) _start();
  }

  Future<void> _start() async {
    if (_c != null) {
      if (_ready) await _c!.play();
      return;
    }
    // a full URL (e.g. Cloudinary) or a file name inside assets/Videos/
    final opts = VideoPlayerOptions(mixWithOthers: true);
    final c = widget.file.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(widget.file),
            videoPlayerOptions: opts)
        : VideoPlayerController.asset('$kVid${widget.file}',
            videoPlayerOptions: opts);
    _c = c;
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      if (widget.play) await c.play();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      // missing video file: keep the black placeholder
    }
  }

  @override
  void didUpdateWidget(LoopVideo old) {
    super.didUpdateWidget(old);
    if (widget.play != old.play) {
      if (widget.play) {
        _start();
      } else if (_ready) {
        _c?.pause();
      }
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (!_ready || c == null) return const ColoredBox(color: Colors.black);
    final s = c.value.size;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: s.width, height: s.height, child: VideoPlayer(c)),
      ),
    );
  }
}


/// Fade + slide up + blur-in (same effect as the website hero).
class RevealUp extends StatefulWidget {
  const RevealUp({
    super.key,
    required this.child,
    this.dy = 40,
    this.duration = const Duration(milliseconds: 1200),
    this.delay = Duration.zero,
  });
  final Widget child;
  final double dy;
  final Duration duration;
  final Duration delay;

  @override
  State<RevealUp> createState() => _RevealUpState();
}

class _RevealUpState extends State<RevealUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = const Cubic(0.22, 1, 0.36, 1).transform(_c.value);
        Widget w = Transform.translate(
          offset: Offset(0, (1 - t) * widget.dy),
          child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
        );
        final s = (1 - t) * 6;
        if (s > 0.05) {
          w = ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: s, sigmaY: s), child: w);
        }
        return w;
      },
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: kInk)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: kMuted)),
            ),
        ],
      ),
    );
  }
}

class PillTag extends StatelessWidget {
  const PillTag(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration:
          BoxDecoration(color: wh(0.92), borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: kInk)),
    );
  }
}

class CircleBtn extends StatelessWidget {
  const CircleBtn({super.key, required this.icon, required this.onTap, this.size = 40});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: wh(0.92), shape: BoxShape.circle),
        child: Icon(icon, size: 19, color: kInk),
      ),
    );
  }
}

InputDecoration inputDec(String hint, IconData icon) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9A9A9A), fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: kMuted),
      filled: true,
      fillColor: kBg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.black, width: 1.2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.redAccent)),
    );

ButtonStyle blackButton({double radius = 999, EdgeInsets? padding}) =>
    ElevatedButton.styleFrom(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );

// ---- dates, times and money --------------------------------------------------

const List<String> kVisitTimes = [
  '09:00 AM', '10:30 AM', '12:00 PM', '02:00 PM', '03:30 PM', '05:00 PM',
];
const List<String> kMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];
const List<String> kDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String fmtDate(DateTime d) =>
    '${kDays[d.weekday - 1]}, ${d.day} ${kMonths[d.month - 1]} ${d.year}';

/// 12500 -> "12,500"
String commas(num v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 500000 -> "$ 500,000"
String money(num v) => '\$ ${commas(v)}';

/// "2h ago", "3d ago" …
String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${d.inDays ~/ 7}w ago';
}

// ---- shared widgets ------------------------------------------------------------

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.buttonText,
    this.onButton,
  });
  final IconData icon;
  final String title, text;
  final String? buttonText;
  final VoidCallback? onButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration:
                const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Icon(icon, size: 38, color: kMuted),
          ),
          const SizedBox(height: 18),
          Text(title,
              style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, height: 1.5)),
          if (buttonText != null) ...[
            const SizedBox(height: 22),
            ElevatedButton(
                style: blackButton(), onPressed: onButton, child: Text(buttonText!)),
          ],
        ],
      ),
    );
  }
}

void pushPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Text(text),
    ));
}

