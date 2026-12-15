// =============================================================================
//  booking_pages.dart – my bookings and "Book a visit"
//  Bookings live in the Firestore `bookings` collection. The admin app
//  confirms / cancels them.
// =============================================================================

import 'package:flutter/material.dart';

import '../tabs/account_tab.dart';
import '../core/app_state.dart';
import 'auth_pages.dart';
import '../core/core.dart';
import '../model/models.dart';
import 'property_pages.dart';

// ---------------------------------------------------------------------------
// My Bookings
// ---------------------------------------------------------------------------
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final BookingStatus status;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: status.color.withAlpha(32), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 13, color: status.color),
          const SizedBox(width: 4),
          Text(status.label,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w800, color: status.color)),
        ],
      ),
    );
  }
}

class BookingCard extends StatelessWidget {
  const BookingCard(this.b, {super.key, this.onCancel});
  final Booking b;
  final VoidCallback? onCancel;

  Widget _info(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(children: [
          Icon(i, size: 15, color: kMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: kInk)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final tag = 'bk-${b.id}';
    final canCancel = onCancel != null && b.status != BookingStatus.cancelled;
    return GestureDetector(
      onTap: () {
        final p = appState.propertyById(b.propertyId);
        if (p != null) openDetail(context, p, tag);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: bk(0.05), blurRadius: 16, offset: const Offset(0, 5))
          ],
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    width: 96,
                    height: 104,
                    child: Hero(tag: tag, child: appImage(b.propertyImage)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusChip(b.status),
                      const SizedBox(height: 8),
                      Text(b.propertyTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16.5,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              color: kInk)),
                      _info(Icons.calendar_today_outlined, fmtDate(b.date)),
                      _info(Icons.access_time, b.time),
                    ],
                  ),
                ),
              ],
            ),
            if (b.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: kBg, borderRadius: BorderRadius.circular(14)),
                child: Text('Note: ${b.note}',
                    style: const TextStyle(color: kMuted, fontSize: 12.5)),
              ),
            ],
            if (canCancel) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.close, size: 16, color: Colors.redAccent),
                  label: const Text('Cancel visit',
                      style: TextStyle(
                          color: Colors.redAccent, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});
  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  BookingStatus? _filter; // null = all

  Future<void> _cancel(Booking b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Cancel this visit?'),
        content: Text('${b.propertyTitle} on ${fmtDate(b.date)} at ${b.time}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel visit',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true) appState.cancelBooking(b.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: kBg,
        title: const Text('My Bookings', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final all = appState.myBookings;
          final list = all.where((b) => _filter == null || b.status == _filter).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in <BookingStatus?>[null, ...BookingStatus.values])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: _filter == f ? Colors.black : Colors.white,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(
                              f == null
                                  ? 'All (${all.length})'
                                  : '${f.label} (${all.where((b) => b.status == f).length})',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _filter == f ? Colors.white : kMuted),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'No bookings here',
                  text: 'Book a private visit from any property page.',
                  buttonText: 'Discover properties',
                  onButton: () {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    appState.go(1, filter: 'All', query: '');
                  },
                )
              else
                for (final b in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: BookingCard(b, onCancel: () => _cancel(b)),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Book a visit (login required – see requireLogin / bookVisit)
// ---------------------------------------------------------------------------

/// Called by the "Book a Visit" buttons. Asks the user to log in first, then
/// opens the booking screen automatically.
Future<void> bookVisit(BuildContext context, Property p) async {
  final ok = await requireLogin(context,
      message: 'Please log in or create an account to book a property.');
  if (!ok || !context.mounted) return;
  pushPage(context, BookingPage(p));
}

class BookingPage extends StatefulWidget {
  const BookingPage(this.p, {super.key});
  final Property p;
  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  late final List<DateTime> _days;
  int _day = 0;
  int? _slot;
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    final base = DateTime(n.year, n.month, n.day);
    _days = List.generate(14, (i) => base.add(Duration(days: i + 1)));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_slot == null || _busy) return;
    setState(() => _busy = true);
    final Booking b;
    try {
      b = await appState.addBooking(
          widget.p, _days[_day], kVisitTimes[_slot!], _note.text.trim());
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, 'Could not book the visit. Please try again.');
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BookingSuccessDialog(b),
    );
    if (!mounted) return;
    if (action == 'view') {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const BookingsPage()));
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final u = appState.user;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: kBg,
        title: const Text('Book a Visit', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
        children: [
          // property summary
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                      width: 84, height: 84, child: appImage(p.image)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(p.location,
                          style: const TextStyle(color: kMuted, fontSize: 13)),
                      const SizedBox(height: 6),
                      Text(p.price,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _label('Your details'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(
              children: [
                Row(
                  children: [
                    UserAvatar(u, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(u?.name ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: kBg, borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, size: 13, color: kMuted),
                          SizedBox(width: 4),
                          Text('Auto-filled',
                              style: TextStyle(fontSize: 11, color: kMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _detail(Icons.mail_outline, u?.email ?? ''),
                const SizedBox(height: 8),
                _detail(Icons.phone_outlined, u?.phone ?? ''),
              ],
            ),
          ),
          _label('Visit date'),
          SizedBox(
            height: 92,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _days.length,
              itemBuilder: (_, i) {
                final d = _days[i];
                final sel = i == _day;
                return GestureDetector(
                  onTap: () => setState(() => _day = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 64,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: sel ? Colors.black : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(kDays[d.weekday - 1],
                            style: TextStyle(
                                fontSize: 12,
                                color: sel ? wh(0.7) : kMuted,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('${d.day}',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: sel ? Colors.white : kInk)),
                        const SizedBox(height: 2),
                        Text(kMonths[d.month - 1],
                            style: TextStyle(
                                fontSize: 12, color: sel ? wh(0.7) : kMuted)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          _label('Visit time'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < kVisitTimes.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _slot = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                    decoration: BoxDecoration(
                      color: _slot == i ? Colors.black : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(kVisitTimes[i],
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: _slot == i ? Colors.white : kInk)),
                  ),
                ),
            ],
          ),
          _label('Note (optional)'),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: inputDec('Anything we should know?', Icons.edit_outlined)
                .copyWith(fillColor: Colors.white),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: bk(0.08), blurRadius: 20, offset: const Offset(0, -4))
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Your visit',
                        style: TextStyle(color: kMuted, fontSize: 12.5)),
                    const SizedBox(height: 2),
                    Text(
                      _slot == null
                          ? 'Choose a time'
                          : '${_days[_day].day} ${kMonths[_days[_day].month - 1]} • ${kVisitTimes[_slot!]}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15.5),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: blackButton(),
                onPressed: (_slot == null || _busy) ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.3, color: Colors.white))
                    : const Text('Book Visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(IconData i, String t) => Row(
        children: [
          Icon(i, size: 18, color: kMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 14))),
        ],
      );
}

class _BookingSuccessDialog extends StatelessWidget {
  const _BookingSuccessDialog(this.b);
  final Booking b;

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
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                    color: Color(0xFF16A34A), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 42),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Visit requested!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              '${b.propertyTitle}\n${fmtDate(b.date)} at ${b.time}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, height: 1.5),
            ),
            const SizedBox(height: 10),
            StatusChip(b.status),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: blackButton(),
                onPressed: () => Navigator.pop(context, 'view'),
                child: const Text('View My Bookings'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'done'),
              child: const Text('Done', style: TextStyle(color: kMuted)),
            ),
          ],
        ),
      ),
    );
  }
}
