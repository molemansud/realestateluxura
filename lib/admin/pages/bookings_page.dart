// =============================================================================
//  bookings_page.dart – booking requests from customers
//  Confirm / cancel updates Firestore and notifies the customer app.
// =============================================================================

import 'package:flutter/material.dart';

import '../brain.dart';
import '../classes.dart';
import '../store.dart';

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});
  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final all = store.bookings;
        final list = all.where((b) => _filter == 'All' || b.status.label == _filter).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
          children: [
            PageBody(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                PageTitle('Bookings', '${all.where((b) => b.status == BStatus.pending).length} requests waiting for your answer'),
                FilterChips(
                  options: ['All', for (final s in BStatus.values) s.label],
                  value: _filter,
                  onChanged: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 18),
                if (list.isEmpty)
                  const EmptyBox(Icons.event_busy_outlined, 'No bookings here')
                else
                  for (final b in list) Padding(padding: const EdgeInsets.only(bottom: 14), child: BookingTile(b)),
              ]),
            ),
          ],
        );
      },
    );
  }
}

class BookingTile extends StatelessWidget {
  const BookingTile(this.b, {super.key});
  final AdminBooking b;

  Widget _cell(IconData icon, String top, String value) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 17, color: kMuted),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(top, style: const TextStyle(color: kMuted, fontSize: 11.5)),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final actions = Wrap(spacing: 8, runSpacing: 8, children: [
      if (b.status != BStatus.confirmed)
        ElevatedButton.icon(
          onPressed: () {
            store.setBooking(b, BStatus.confirmed);
            snack(context, 'Booking confirmed for ${b.customer}');
          },
          icon: const Icon(Icons.check, size: 16),
          label: const Text('Confirm'),
          style: ElevatedButton.styleFrom(backgroundColor: kGreen, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      if (b.status != BStatus.cancelled)
        OutlinedButton.icon(
          onPressed: () async {
            if (await confirm(context, 'Cancel booking?', '${b.customer} will be notified.', yes: 'Cancel booking', danger: true)) {
              store.setBooking(b, BStatus.cancelled);
            }
          },
          icon: const Icon(Icons.close, size: 16),
          label: const Text('Cancel'),
          style: OutlinedButton.styleFrom(foregroundColor: kRed, side: BorderSide(color: kRed.withAlpha(90)), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      OutlinedButton.icon(
        onPressed: () => callPlaceholder(context, b.customer, b.phone),
        icon: const Icon(Icons.phone_outlined, size: 16),
        label: const Text('Call'),
        style: OutlinedButton.styleFrom(foregroundColor: kInk, side: const BorderSide(color: kLine), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ),
    ]);

    return AdminCard(
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 860;
        final head = Row(children: [
          Avatar(b.customer, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(b.customer, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              Text(b.phone, style: const TextStyle(color: kMuted, fontSize: 13)),
            ]),
          ),
          if (!wide) StatusPill(b.status.label, b.status.color),
        ]);
        if (wide) {
          return Row(children: [
            SizedBox(width: 250, child: head),
            const SizedBox(width: 16),
            Expanded(flex: 3, child: _cell(Icons.apartment_outlined, 'Property', b.property)),
            Expanded(flex: 3, child: _cell(Icons.calendar_today_outlined, 'Date', fmtDate(b.date))),
            Expanded(flex: 2, child: _cell(Icons.access_time, 'Time', b.time)),
            SizedBox(width: 110, child: Align(alignment: Alignment.centerLeft, child: StatusPill(b.status.label, b.status.color))),
            actions,
          ]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          head,
          const SizedBox(height: 14),
          Wrap(spacing: 22, runSpacing: 10, children: [
            _cell(Icons.apartment_outlined, 'Property', b.property),
            _cell(Icons.calendar_today_outlined, 'Date', fmtDate(b.date)),
            _cell(Icons.access_time, 'Time', b.time),
          ]),
          const SizedBox(height: 14),
          actions,
        ]);
      }),
    );
  }
}
