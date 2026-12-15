// =============================================================================
//  customers_page.dart – customers (the `users` collection of the customer app)
// =============================================================================

import 'package:flutter/material.dart';

import '../brain.dart';
import '../classes.dart';
import '../store.dart';

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});
  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  String _q = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: _content);

  Widget _content(BuildContext context, Widget? _) {
    final q = _q.trim().toLowerCase();
    final list = store.customers.where((c) => q.isEmpty || '${c.name} ${c.email} ${c.phone}'.toLowerCase().contains(q)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 40),
      children: [
        PageBody(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PageTitle('Customers', '${store.totalUsers} registered users • showing ${list.length}'),
            SearchField(hint: 'Search by name, email or phone', onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 18),
            if (list.isEmpty)
              const EmptyBox(Icons.person_search_outlined, 'No customers found')
            else
              AdminCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [
                  for (var i = 0; i < list.length; i++) ...[
                    _row(context, list[i]),
                    if (i != list.length - 1) const Divider(height: 1, indent: 20, endIndent: 20, color: kLine),
                  ],
                ]),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, Customer c) {
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CustomerDetailPage(c))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: LayoutBuilder(builder: (context, b) {
          final wide = b.maxWidth >= 640;
          return Row(children: [
            Avatar(c.name, size: 46, image: c.avatar),
            const SizedBox(width: 14),
            Expanded(
              flex: 3,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                Text(c.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 13)),
              ]),
            ),
            if (wide) Expanded(flex: 2, child: Text(c.phone, style: const TextStyle(fontSize: 13.5))),
            if (wide) StatusPill(c.active ? 'Active' : 'Inactive', c.active ? kGreen : kMuted),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: kMuted),
          ]);
        }),
      ),
    );
  }
}

class CustomerDetailPage extends StatelessWidget {
  const CustomerDetailPage(this.c, {super.key});
  final Customer c;

  Widget _info(IconData i, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(12)), child: Icon(i, size: 19, color: kInk)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final bookings = store.bookings.where((b) => b.userEmail == c.email).toList();
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(backgroundColor: kBg, surfaceTintColor: kBg, title: const Text('Customer details', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(28)),
                child: Row(children: [
                  Avatar(c.name, size: 76, image: c.avatar),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      StatusPill(c.active ? 'Active customer' : 'Inactive', c.active ? const Color(0xFF4ADE80) : const Color(0xFF9CA3AF)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              AdminCard(
                child: Column(children: [
                  _info(Icons.mail_outline, 'Email', c.email),
                  _info(Icons.phone_outlined, 'Phone', c.phone),
                  _info(Icons.calendar_today_outlined, 'Member since', fmtDate(c.joined)),
                  _info(Icons.event_available_outlined, 'Bookings', '${bookings.length}'),
                ]),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => callPlaceholder(context, c.name, c.phone),
                style: blackBtn(),
                icon: const Icon(Icons.phone_outlined, size: 18),
                label: const Text('Call'),
              ),
              if (bookings.isNotEmpty) ...[
                const SizedBox(height: 16),
                AdminCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Bookings', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    for (final b in bookings)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(b.property, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${fmtDate(b.date)} • ${b.time}', style: const TextStyle(color: kMuted, fontSize: 12.5)),
                            ]),
                          ),
                          StatusPill(b.status.label, b.status.color),
                        ]),
                      ),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
