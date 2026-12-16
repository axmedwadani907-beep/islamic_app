import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'home_page.dart';
import 'knowledge_page.dart';
import 'more_hub_page.dart';
import 'quran_page.dart';
import 'worship_hub_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedPage = 0;

  void goTo(int i) => setState(() => selectedPage = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(onNavigate: goTo),
      const QuranPage(),
      const WorshipHubPage(),
      const KnowledgePage(),
      const MoreHubPage(),
    ];

    return Scaffold(
      // Each page has its own AppBar which handles the status-bar inset;
      // a top SafeArea here left a pale strip above the green app bar.
      body: pages[selectedPage],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedPage,
        onDestinationSelected: goTo,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: AppStrings.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: AppStrings.navQuran,
          ),
          NavigationDestination(
            icon: const Icon(Icons.mosque_outlined),
            selectedIcon: const Icon(Icons.mosque_rounded),
            label: AppStrings.navWorship,
          ),
          NavigationDestination(
            icon: const Icon(Icons.school_outlined),
            selectedIcon: const Icon(Icons.school_rounded),
            label: AppStrings.navKnowledge,
          ),
          NavigationDestination(
            icon: const Icon(Icons.apps_outlined),
            selectedIcon: const Icon(Icons.apps_rounded),
            label: AppStrings.navMore,
          ),
        ],
      ),
    );
  }
}
