
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'customer/tabs/account_tab.dart';
import 'customer/core/app_state.dart';
import 'customer/tabs/browse_tabs.dart';
import 'customer/core/core.dart';
import 'customer/tabs/home_tab.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Entry point of the application 
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
//Allow to chnage some system UI overlay styles
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await appState.load();

  runApp(const LuxoraApp());
}

class LuxoraApp extends StatelessWidget {
  const LuxoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LUXORA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
        splashFactory: InkRipple.splashFactory,
      ),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return PopScope(
          // back button on another tab returns to Home first
          canPop: appState.tab == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) appState.go(0);
          },
          child: Scaffold(
            extendBody: true,
            body: IndexedStack(
              index: appState.tab,
              children: const [
                HomeTab(),
                DiscoverTab(),
                FavoritesTab(),
                AccountTab(),
              ],
            ),
            bottomNavigationBar: const FloatingNav(),
          ),
        );
      },
    );
  }
}

class FloatingNav extends StatelessWidget {
  const FloatingNav({super.key});

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.explore_outlined, Icons.explore, 'Discover'),
    (Icons.favorite_border, Icons.favorite, 'Favorite'),
    (Icons.person_outline, Icons.person, 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Container(
            height: 66,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(33),
              boxShadow: [
                BoxShadow(
                    color: bk(0.25), blurRadius: 24, offset: const Offset(0, 8))
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < _items.length; i++)
                  _NavItem(
                    outlined: _items[i].$1,
                    filled: _items[i].$2,
                    label: _items[i].$3,
                    selected: appState.tab == i,
                    badge: i == 2 ? appState.favoriteCount : 0,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      appState.go(i);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.outlined,
    required this.filled,
    required this.label,
    required this.selected,
    required this.badge,
    required this.onTap,
  });
  final IconData outlined, filled;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Badge(
      isLabelVisible: badge > 0 && !selected,
      label: Text('$badge'),
      child: Icon(selected ? filled : outlined,
          size: 23, color: selected ? Colors.black : wh(0.7)),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: selected ? 112 : 52,
        height: 48,
        decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(24)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            if (selected) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    softWrap: false,
                    style: const TextStyle(
                        color: Colors.black,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
