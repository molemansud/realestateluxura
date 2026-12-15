// =============================================================================
//  property_pages.dart – property cards and details page
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import 'booking_pages.dart';
import '../core/core.dart';
import '../model/models.dart';

// =============================================================================
// SHARED PROPERTY WIDGETS
// =============================================================================

void openDetail(BuildContext context, Property p, String heroTag) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => PropertyDetailPage(p, heroTag: heroTag)),
  );
}

class FavButton extends StatelessWidget {
  const FavButton(this.p, {super.key, this.size = 38});
  final Property p;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final fav = appState.isFav(p.id);
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            appState.toggleFav(p.id);
          },
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: wh(0.92), shape: BoxShape.circle),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                fav ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(fav),
                size: size * 0.52,
                color: fav ? Colors.redAccent : kInk,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Large card used in Discover and Favorite.
class PropertyTile extends StatelessWidget {
  const PropertyTile(this.p, {super.key, required this.heroPrefix});
  final Property p;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final tag = '$heroPrefix-${p.id}';
    return GestureDetector(
      onTap: () => openDetail(context, p, tag),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: bk(0.05), blurRadius: 18, offset: const Offset(0, 6))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 11,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(tag: tag, child: appImage(p.image)),
                    Positioned(top: 12, left: 12, child: PillTag(p.status)),
                    Positioned(top: 8, right: 8, child: FavButton(p)),
                    if (p.video.isNotEmpty)
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: bk(0.55),
                            borderRadius: BorderRadius.circular(20)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded,
                                size: 15, color: Colors.white),
                            SizedBox(width: 2),
                            Text('Video',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                        size: 15, color: kMuted),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(p.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              color: kMuted,
                              fontWeight: FontWeight.w500)),
                    ),
                  ]),
                  const SizedBox(height: 5),
                  Text(p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: kInk)),
                  const SizedBox(height: 6),
                  Text(p.specs,
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Text(p.price,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: kInk)),
                    const Spacer(),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                          color: Colors.black, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_outward,
                          size: 18, color: Colors.white),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small card for the horizontal list on Home.
class PropertyMini extends StatelessWidget {
  const PropertyMini(this.p, {super.key});
  final Property p;

  @override
  Widget build(BuildContext context) {
    final tag = 'home-${p.id}';
    return GestureDetector(
      onTap: () => openDetail(context, p, tag),
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 14),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: bk(0.05), blurRadius: 14, offset: const Offset(0, 5))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 160,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(tag: tag, child: appImage(p.image)),
                    Positioned(top: 10, left: 10, child: PillTag(p.status)),
                    Positioned(top: 6, right: 6, child: FavButton(p, size: 34)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(height: 3),
                  Text(p.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: kMuted)),
                  const SizedBox(height: 8),
                  Text(p.price,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays property cards in 1 column on phones, 2 on wide screens.
class PropertyList extends StatelessWidget {
  const PropertyList(this.items, {super.key, required this.heroPrefix});
  final List<Property> items;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth >= 700 ? 2 : 1;
      final w = (box.maxWidth - 16 * (cols - 1)) / cols;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final p in items)
            SizedBox(width: w, child: PropertyTile(p, heroPrefix: heroPrefix)),
        ],
      );
    });
  }
}

// =============================================================================
// PART 8 – PROPERTY DETAILS PAGE
// =============================================================================

class PropertyDetailPage extends StatefulWidget {
  const PropertyDetailPage(this.p, {super.key, required this.heroTag});
  final Property p;
  final String heroTag;

  @override
  State<PropertyDetailPage> createState() => _PropertyDetailPageState();
}

class _PropertyDetailPageState extends State<PropertyDetailPage> {
  bool _video = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: kBg,
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 400,
              pinned: true,
              backgroundColor: Colors.black,
              surfaceTintColor: Colors.black,
              automaticallyImplyLeading: false,
              leadingWidth: 64,
              leading: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Center(
                  child: CircleBtn(
                      icon: Icons.arrow_back_ios_new,
                      onTap: () => Navigator.of(context).pop()),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(child: FavButton(p, size: 40)),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(tag: widget.heroTag, child: appImage(p.image)),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 400),
                        opacity: _video ? 1 : 0,
                        child: LoopVideo(p.video, play: _video),
                      ),
                    ),
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [bk(0.35), Colors.transparent, bk(0.45)],
                          ),
                        ),
                      ),
                    ),
                    if (p.video.isNotEmpty)
                    Positioned(
                      left: 20,
                      bottom: 22,
                      child: GestureDetector(
                        onTap: () => setState(() => _video = !_video),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                              color: wh(0.92),
                              borderRadius: BorderRadius.circular(24)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  _video
                                      ? Icons.image_outlined
                                      : Icons.play_arrow_rounded,
                                  size: 20,
                                  color: kInk),
                              const SizedBox(width: 6),
                              Text(_video ? 'Show photo' : 'Play video',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: kInk)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                transform: Matrix4.translationValues(0, -1, 0),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
                decoration: const BoxDecoration(color: kBg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(p.status,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const Spacer(),
                        const Icon(Icons.star_rounded,
                            color: Color(0xFFD4A017), size: 20),
                        const SizedBox(width: 3),
                        const Text('5.0',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(p.title,
                        style: const TextStyle(
                            fontSize: 28,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            color: kInk)),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.location_on_outlined,
                          size: 18, color: kMuted),
                      const SizedBox(width: 4),
                      Text(p.location,
                          style: const TextStyle(color: kMuted, fontSize: 14.5)),
                    ]),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final s in p.specList)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(specIcon(s), size: 18, color: kInk),
                                const SizedBox(width: 8),
                                Text(s,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('About this property',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(p.description,
                        style: const TextStyle(color: kMuted, height: 1.65)),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24)),
                      child: Row(
                        children: [
                          ClipOval(child: appImage('a1.jpg', width: 52, height: 52)),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Luxora Agent',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800, fontSize: 15.5)),
                                SizedBox(height: 2),
                                Text('Listing specialist',
                                    style: TextStyle(color: kMuted, fontSize: 13)),
                              ],
                            ),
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
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Price',
                        style: TextStyle(color: kMuted, fontSize: 12.5)),
                    Text(p.price,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  style: blackButton(),
                  onPressed: () => bookVisit(context, p), // asks to log in first
                  child: const Text('Book a Visit'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
