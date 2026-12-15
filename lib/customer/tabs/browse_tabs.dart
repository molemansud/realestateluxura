// =============================================================================
//  browse_tabs.dart – Discover and Favorite tabs
//  Search / filter / sort the live property list, and the saved homes.
// =============================================================================

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/core.dart';
import '../model/models.dart';
import '../pages/property_pages.dart';

const List<String> kFilters = ['All', 'For Sale', 'For Rent', 'For Investment'];

class DiscoverTab extends StatefulWidget {
  const DiscoverTab({super.key});
  @override
  State<DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<DiscoverTab> {
  final _ctrl = TextEditingController();
  int _sort = 0; // 0 default, 1 price low-high, 2 price high-low

  @override
  void initState() {
    super.initState();
    appState.addListener(_sync);
  }

  @override
  void dispose() {
    appState.removeListener(_sync);
    _ctrl.dispose();
    super.dispose();
  }

  // keeps the text field equal to appState.query (Home search sets it)
  void _sync() {
    if (_ctrl.text != appState.query) {
      _ctrl.value = TextEditingValue(
        text: appState.query,
        selection: TextSelection.collapsed(offset: appState.query.length),
      );
    }
  }

  List<Property> _results() {
    final q = appState.query.trim().toLowerCase();
    final list = appState.properties.where((p) {
      final okFilter = appState.filter == 'All' || p.status == appState.filter;
      final okQuery =
          q.isEmpty || '${p.title} ${p.location} ${p.specs}'.toLowerCase().contains(q);
      return okFilter && okQuery;
    }).toList();
    if (_sort == 1) list.sort((a, b) => a.priceValue.compareTo(b.priceValue));
    if (_sort == 2) list.sort((a, b) => b.priceValue.compareTo(a.priceValue));
    return list;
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
            final items = _results();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
              children: [
                const Text('Discover',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: kInk)),
                const SizedBox(height: 4),
                const Text('Find the home that fits your lifestyle',
                    style: TextStyle(color: kMuted)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 54,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: kMuted),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                onChanged: appState.setQuery,
                                textInputAction: TextInputAction.search,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                  hintText: 'Search properties…',
                                  hintStyle: TextStyle(
                                      color: Color(0xFF9A9A9A), fontSize: 14.5),
                                ),
                              ),
                            ),
                            if (appState.query.isNotEmpty)
                              GestureDetector(
                                onTap: () => appState.setQuery(''),
                                child: const Icon(Icons.close, size: 19, color: kMuted),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    PopupMenuButton<int>(
                      onSelected: (v) => setState(() => _sort = v),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 0, child: Text('Default')),
                        PopupMenuItem(value: 1, child: Text('Price: low to high')),
                        PopupMenuItem(value: 2, child: Text('Price: high to low')),
                      ],
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(20)),
                        child: const Icon(Icons.tune, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in kFilters)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => appState.setFilter(f),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 11),
                              decoration: BoxDecoration(
                                color: appState.filter == f
                                    ? Colors.black
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Text(f,
                                  style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: appState.filter == f
                                          ? Colors.white
                                          : kMuted)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('${items.length} ${items.length == 1 ? 'property' : 'properties'}',
                    style: const TextStyle(
                        color: kMuted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  EmptyState(
                    icon: Icons.search_off,
                    title: 'No properties found',
                    text: 'Try a different search or filter.',
                    buttonText: 'Clear filters',
                    onButton: () => appState.go(1, filter: 'All', query: ''),
                  )
                else
                  PropertyList(items, heroPrefix: 'disc'),
              ],
            );
          },
        ),
      ),
    );
  }
}

// =============================================================================
// PART 6 – FAVORITE TAB
// =============================================================================

class FavoritesTab extends StatelessWidget {
  const FavoritesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final items = appState.favoriteProperties;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
              children: [
                const Text('Favorite',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: kInk)),
                const SizedBox(height: 4),
                Text(
                    items.isEmpty
                        ? 'Homes you love will appear here'
                        : '${items.length} saved ${items.length == 1 ? 'home' : 'homes'}',
                    style: const TextStyle(color: kMuted)),
                const SizedBox(height: 18),
                if (items.isEmpty)
                  EmptyState(
                    icon: Icons.favorite_border,
                    title: 'No favorites yet',
                    text: 'Tap the heart on any property to save it here.',
                    buttonText: 'Discover properties',
                    onButton: () => appState.go(1, filter: 'All', query: ''),
                  )
                else
                  for (final p in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Dismissible(
                        key: ValueKey('fav-${p.id}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => appState.toggleFav(p.id),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 26),
                          decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(28)),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white, size: 28),
                        ),
                        child: PropertyTile(p, heroPrefix: 'fav'),
                      ),
                    ),
                if (items.isNotEmpty)
                  const Center(
                    child: Text('Swipe a card left to remove it',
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
