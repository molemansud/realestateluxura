// =============================================================================
//  dashboard_page.dart – dashboard, stat cards and the 3 charts
//  All numbers come from the live lists in `store`.
// =============================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brain.dart';
import '../classes.dart';
import '../store.dart';

/// Runs a 0 -> 1 animation once and gives the value to [builder].
class Grow extends StatelessWidget {
  const Grow({super.key, required this.builder, this.ms = 1100});
  final Widget Function(double t) builder;
  final int ms;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => builder(v),
    );
  }
}

class LineChartPainter extends CustomPainter {
  LineChartPainter(this.values, this.t, this.color);
  final List<double> values;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final maxV = math.max(values.reduce(math.max), 1.0) * 1.25;
    // grid
    final grid = Paint()..color = kLine..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = h - h * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
    final pts = <Offset>[
      for (var i = 0; i < values.length; i++) Offset(w * i / (values.length - 1), h - values[i] / maxV * h),
    ];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i], b = pts[i + 1];
      final cx = (a.dx + b.dx) / 2;
      line.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pts.last.dx, h)
      ..lineTo(pts.first.dx, h)
      ..close();

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w * t, h));
    canvas.drawPath(
      fill,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withAlpha(70), color.withAlpha(0)]).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(line, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round);
    for (final p in pts) {
      canvas.drawCircle(p, 5, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.5);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LineChartPainter old) => old.t != t || old.values != values;
}

class BarChartPainter extends CustomPainter {
  BarChartPainter(this.values, this.t);
  final List<double> values;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final maxV = math.max(values.reduce(math.max), 1.0) * 1.15;
    final slot = w / values.length;
    final bw = slot * 0.46;
    for (var i = 0; i < values.length; i++) {
      final bh = values[i] / maxV * h * t;
      final x = slot * i + (slot - bw) / 2;
      final rect = RRect.fromRectAndCorners(Rect.fromLTWH(x, h - bh, bw, bh), topLeft: const Radius.circular(10), topRight: const Radius.circular(10));
      canvas.drawRRect(rect, Paint()..color = i == values.length - 1 ? Colors.black : const Color(0xFFD9DEE7));
    }
  }

  @override
  bool shouldRepaint(covariant BarChartPainter old) => old.t != t;
}

class DonutPainter extends CustomPainter {
  DonutPainter(this.values, this.colors, this.t);
  final List<double> values;
  final List<Color> colors;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total == 0) return;
    const stroke = 24.0;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: math.min(size.width, size.height) / 2 - stroke / 2);
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * t;
      canvas.drawArc(rect, start, math.max(0, sweep - 0.05), false,
          Paint()..color = colors[i]..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) => old.t != t || old.values != values;
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth - 44;
          final statCols = w >= 1000 ? 4 : 2;
          final statW = (w - 16 * (statCols - 1)) / statCols;
          final wide = w >= 980;

          final List<(IconData, String, int, String?, Color)> stats = [
            (Icons.apartment_outlined, 'Total Properties', store.totalProperties, store.propertiesTrend, kBlue),
            (Icons.verified_outlined, 'Active Listings', store.activeListings, store.activeTrend, kGreen),
            (Icons.event_available_outlined, 'Bookings Today', store.bookingsToday, store.bookingsTrend, kAmber),
            (Icons.groups_outlined, 'Total Users', store.totalUsers, store.usersTrend, const Color(0xFF7C3AED)),
          ];

          final trend = AdminCard(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Bookings this week', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              const Text('Visit requests received per day', style: TextStyle(color: kMuted, fontSize: 13)),
              const SizedBox(height: 22),
              SizedBox(
                height: 210,
                child: Grow(builder: (t) => CustomPaint(size: Size.infinite, painter: LineChartPainter(store.bookingsThisWeek, t, Colors.black))),
              ),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                for (final d in kDays) Text(d, style: const TextStyle(color: kMuted, fontSize: 12)),
              ]),
            ]),
          );

          final counts = [for (final s in PStatus.values) store.properties.where((p) => p.status == s).length.toDouble()];
          final donut = AdminCard(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Listings by status', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: 170,
                  height: 170,
                  child: Stack(alignment: Alignment.center, children: [
                    Grow(builder: (t) => CustomPaint(size: const Size(170, 170), painter: DonutPainter(counts, [for (final s in PStatus.values) s.color], t))),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${store.totalProperties}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                      const Text('Listings', style: TextStyle(color: kMuted, fontSize: 12)),
                    ]),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(spacing: 16, runSpacing: 8, children: [
                for (var i = 0; i < PStatus.values.length; i++)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: PStatus.values[i].color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text('${PStatus.values[i].label} (${counts[i].round()})', style: const TextStyle(fontSize: 12.5, color: kMuted)),
                  ]),
              ]),
            ]),
          );

          final revenue = store.soldValueByMonth;
          final rl = [for (final m in store.lastSixMonths) kMonths[m.month - 1]];
          final revTrend = pct(revenue.last, revenue[revenue.length - 2]);
          final bars = AdminCard(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Revenue', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                StatusPill('$revTrend vs last period', revTrend.startsWith('-') ? kRed : kGreen),
              ]),
              const SizedBox(height: 4),
              const Text('Value of properties sold, in thousands', style: TextStyle(color: kMuted, fontSize: 13)),
              const SizedBox(height: 20),
              SizedBox(height: 190, child: Grow(builder: (t) => CustomPaint(size: Size.infinite, painter: BarChartPainter(revenue, t)))),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [for (final m in rl) Text(m, style: const TextStyle(color: kMuted, fontSize: 12))]),
            ]),
          );

          final recent = AdminCard(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Recent bookings', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                TextButton(onPressed: () => store.go(2), child: const Text('View all', style: TextStyle(color: kInk, fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 6),
              if (store.bookings.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Text('No bookings yet', style: TextStyle(color: kMuted))),
              for (final b in store.bookings.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Avatar(b.customer, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(b.customer, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        Text('${b.property} • ${b.time}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 12.5)),
                      ]),
                    ),
                    StatusPill(b.status.label, b.status.color),
                  ]),
                ),
            ]),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
            children: [
              PageBody(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PageTitle('Good ${DateTime.now().hour < 12 ? 'morning' : 'afternoon'}, ${store.adminName.split(' ').first}', "Here's what is happening at Luxora today.  ${fmtDate(DateTime.now())}"),
                  Wrap(spacing: 16, runSpacing: 16, children: [
                    for (var i = 0; i < stats.length; i++) SizedBox(width: statW, child: StatCard(stats[i].$1, stats[i].$2, stats[i].$3, stats[i].$4, stats[i].$5, i)),
                  ]),
                  const SizedBox(height: 16),
                  if (wide) ...[
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: trend), const SizedBox(width: 16), Expanded(flex: 2, child: donut)]),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 2, child: bars), const SizedBox(width: 16), Expanded(flex: 3, child: recent)]),
                  ] else ...[
                    trend,
                    const SizedBox(height: 16),
                    donut,
                    const SizedBox(height: 16),
                    bars,
                    const SizedBox(height: 16),
                    recent,
                  ],
                ]),
              ),
            ],
          );
        });
      },
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard(this.icon, this.label, this.value, this.trend, this.color, this.index, {super.key});
  final IconData icon;
  final String label;
  final String? trend;
  final int value, index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final up = !(trend ?? '').startsWith('-');
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + index * 120),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 20 * (1 - t)), child: child)),
      child: AdminCard(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 23),
            ),
            const Spacer(),
            if (trend != null) ...[
              Icon(up ? Icons.trending_up : Icons.trending_down, size: 16, color: up ? kGreen : kRed),
              const SizedBox(width: 3),
              Text(trend!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: up ? kGreen : kRed)),
            ],
          ]),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) {
              final n = v.round();
              final s = n >= 1000 ? '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}' : '$n';
              return Text(s, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1));
            },
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
        ]),
      ),
    );
  }
}
