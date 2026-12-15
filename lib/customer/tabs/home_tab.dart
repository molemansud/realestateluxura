// =============================================================================
//  home_tab.dart – the Home tab
//  Hero, featured properties, services and footer.
// =============================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/core.dart';
import '../pages/property_pages.dart';

// ---- static marketing content (not data) ---------------------------------------

const List<(String, String)> kServices = [
  ('Luxury Property Consultation',
      'Premium curated homes matching your lifestyle.'),
  ('Investment Strategy', 'High-value real estate investment guidance.'),
  ('Personalized Service', 'Tailored support for your entire journey.'),
];

/// A video that plays only while its tab is the selected one.
class TabVideo extends StatelessWidget {
  const TabVideo(this.file, {super.key, this.tab = 0});
  final String file;
  final int tab;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (_, __) => LoopVideo(file, play: appState.tab == tab),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kBg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
          children: [
            const _HomeTopBar(),
            const SizedBox(height: 16),
            const _HomeSearch(),
            const SizedBox(height: 18),
            const _HeroCard(),
            const SizedBox(height: 18),
            const _CategoryRow(),
            SectionHeader('Featured Properties',
                action: 'See all', onAction: () => appState.go(1, filter: 'All', query: '')),
            const _FeaturedList(),
            const SizedBox(height: 26),
            const _DreamBanner(),
            const SectionHeader('Our Services'),
            const _ServicesSection(),
            const SizedBox(height: 18),
            const _AgentsCard(),
            const SizedBox(height: 26),
            const _CtaBanner(),
            const SizedBox(height: 26),
           
          ],
        ),
      ),
    );
  }
}

/// Horizontal list of the newest properties (live from Firestore).
class _FeaturedList extends StatelessWidget {
  const _FeaturedList();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = appState.properties.take(6).toList();
        if (items.isEmpty) {
          return SizedBox(
            height: 292,
            child: Center(
              child: appState.loadingProperties
                  ? const CircularProgressIndicator(color: Colors.black)
                  : Text(appState.loadError ?? 'No properties available yet',
                      style: const TextStyle(color: kMuted)),
            ),
          );
        }
        return SizedBox(
          height: 292,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            itemBuilder: (_, i) => PropertyMini(items[i]),
          ),
        );
      },
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final first = appState.name.trim().split(' ').first;
        return Row(
          children: [
            ClipOval(child: appImage('logowb.jpg', width: 44, height: 44)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LUXORA',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: kInk)),
                  Text(first.isEmpty ? 'Welcome' : 'Hello, $first',
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomeSearch extends StatefulWidget {
  const _HomeSearch();
  @override
  State<_HomeSearch> createState() => _HomeSearchState();
}

class _HomeSearchState extends State<_HomeSearch> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const Icon(Icons.search, color: kMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _c,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) {
                appState.go(1, filter: 'All', query: v);
                _c.clear();
                FocusScope.of(context).unfocus();
              },
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
                hintText: 'Search villas, cities, mansions…',
                hintStyle: TextStyle(color: Color(0xFF9A9A9A), fontSize: 14.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 340,
        child: Stack(
          children: [
            Positioned.fill(child: appImage('pic5.png')),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [bk(0.30), bk(0.12), bk(0.62)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: 30,
              child: RevealUp(
                dy: 50,
                duration: const Duration(milliseconds: 1800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(
                            fontSize: 38,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                        children: [
                          TextSpan(text: 'FIND YOUR\n'),
                          TextSpan(text: 'PERFECT', style: kSerifItalic),
                          TextSpan(text: '\nHOME TODAY'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'We provide tailored real estate solutions, guiding you through every step with personalized experiences.',
                      style: TextStyle(color: wh(0.92), height: 1.6, fontSize: 14.5),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: () => appState.go(1, filter: 'All', query: ''),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        padding: const EdgeInsets.fromLTRB(22, 14, 10, 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999)),
                        textStyle: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Get Started Right Now'),
                          const SizedBox(width: 10),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(
                                color: Colors.black, shape: BoxShape.circle),
                            child: const Icon(Icons.arrow_outward,
                                size: 14, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
           
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow();

  Widget _tile(IconData icon, String label) => Expanded(
        child: GestureDetector(
          onTap: () => appState.go(1, filter: label, query: ''),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(
              children: [
                Icon(icon, size: 24, color: kInk),
                const SizedBox(height: 8),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _tile(Icons.sell_outlined, 'For Sale'),
        const SizedBox(width: 10),
        _tile(Icons.key_outlined, 'For Rent'),
        const SizedBox(width: 10),
        _tile(Icons.trending_up, 'For Investment'),
      ],
    );
  }
}

class _DreamBanner extends StatelessWidget {
  const _DreamBanner();
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const TabVideo('v1.mp4'),
            Container(color: bk(0.5)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('✦', style: TextStyle(fontSize: 26, color: Colors.white)),
                  const SizedBox(height: 14),
                  const Text.rich(
                    TextSpan(
                      style: TextStyle(
                          fontSize: 32, height: 1.12, color: Colors.white),
                      children: [
                        TextSpan(text: 'If you can '),
                        TextSpan(text: 'dream it', style: kSerifItalic),
                        TextSpan(text: ',\nwe can '),
                        TextSpan(text: 'build it', style: kSerifItalic),
                        TextSpan(text: '.'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'A personalized perspective on every project, delivered with architectural understanding and masterful craftsmanship.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: wh(0.85), height: 1.6, fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 230,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const TabVideo('vid4.mp4'),
                Container(color: bk(0.35)),
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Premium experiences',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 8),
                        Text('tailored to your lifestyle.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('OUR VALUE',
            style: TextStyle(
                color: Color(0xFFC6A77D),
                fontSize: 12.5,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Luxury Living Designed for You',
            style: kSerif.copyWith(
                fontSize: 30,
                height: 1.15,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF161616))),
        const SizedBox(height: 10),
        const Text(
          'We deliver exclusive property solutions with precision, elegance, and long-term investment value.',
          style: TextStyle(color: kMuted, height: 1.6),
        ),
        const SizedBox(height: 16),
        for (final s in kServices)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.symmetric(horizontal: 18),
                childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                expandedAlignment: Alignment.centerLeft,
                title: Text(s.$1,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15, color: kInk)),
                children: [
                  Text(s.$2, style: const TextStyle(color: kMuted, height: 1.5)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AgentsCard extends StatelessWidget {
  const _AgentsCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(28)),
      child: Row(
        children: [
          SizedBox(
            width: 44 + 30 * 3,
            height: 44,
            child: Stack(
              children: [
                for (var i = 0; i < 4; i++)
                  Positioned(
                    left: i * 30.0,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3)),
                      child: ClipOval(child: appImage('a${i + 1}.jpg')),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('10+ Featured Agents',
                    style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                SizedBox(height: 2),
                Text('★★★★★  5 / 5',
                    style: TextStyle(color: Color(0xFFD4A017), fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CtaBanner extends StatelessWidget {
  const _CtaBanner();
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const TabVideo('vid2.mp4'),
            Container(color: bk(0.5)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('LUXURY REAL ESTATE',
                      style: TextStyle(
                          color: wh(0.7), fontSize: 11.5, letterSpacing: 3.5)),
                  const SizedBox(height: 16),
                  Text('Experience Living\nBeyond Expectations',
                      textAlign: TextAlign.center,
                      style: kSerif.copyWith(
                          fontSize: 32,
                          height: 1.12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 14),
                  Text(
                    'Exclusive properties designed for timeless elegance and modern comfort.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: wh(0.8), height: 1.6),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => appState.go(1, filter: 'All', query: ''),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: wh(0.5)),
                      padding:
                          const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100)),
                    ),
                    child: const Text('Explore Properties',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


