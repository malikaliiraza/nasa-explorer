import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/apod/presentation/pages/apod_page.dart';
import 'features/mars/presentation/pages/mars_page.dart';
import 'features/neo/presentation/pages/neo_page.dart';
import 'features/saved/data/saved_repository.dart';
import 'features/saved/presentation/pages/saved_page.dart';

/// App root: dark space theme + bottom navigation.
///
/// All four tabs are implemented: APOD, Mars Rover photos, Asteroids
/// (NEO feed) and Saved favourites. One [SavedRepository] is shared by
/// the APOD page, the Mars detail page and the Saved tab so a heart tap
/// anywhere shows up in Saved.
class NasaExplorerApp extends StatelessWidget {
  const NasaExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NASA Explorer',
      theme: AppTheme.dark,
      debugShowCheckedModeBanner: false,
      home: const _HomeShell(),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;
  int _savedRefreshToken = 0;
  final SavedRepository _savedRepository = SavedRepository();

  List<Widget> get _pages => [
    ApodPage(savedRepository: _savedRepository),
    MarsPage(savedRepository: _savedRepository),
    const NeoPage(),
    SavedPage(repository: _savedRepository, refreshToken: _savedRefreshToken),
  ];

  void _onTabTapped(int value) {
    setState(() {
      // The Saved page stays alive in the IndexedStack; bumping the
      // token makes it reload each time the tab is opened.
      if (value == 3) _savedRefreshToken++;
      _index = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: _onTabTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.image_outlined),
            activeIcon: Icon(Icons.image),
            label: 'APOD',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.landscape_outlined),
            activeIcon: Icon(Icons.landscape),
            label: 'Mars',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.public_outlined),
            activeIcon: Icon(Icons.public),
            label: 'Asteroids',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_outline),
            activeIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
        ],
      ),
    );
  }
}
