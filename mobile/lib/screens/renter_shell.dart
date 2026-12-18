import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'favorites.dart';
import 'home.dart';
import 'map_screen.dart';

class RenterShell extends StatefulWidget {
  const RenterShell({super.key});
  @override
  State<RenterShell> createState() => _RenterShellState();
}

class _RenterShellState extends State<RenterShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: IndexedStack(index: tab, children: [
        HomeScreen(onOpenMap: () => setState(() => tab = 1)),
        const MapScreen(),
        const FavoritesScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        backgroundColor: Colors.white,
        indicatorColor: C.blueSoft,
        onDestinationSelected: (i) {
          if (i == 3) {
            s.setRole('owner');
          } else {
            setState(() => tab = i);
          }
        },
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Asosiy'),
          const NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map_rounded), label: 'Xarita'),
          NavigationDestination(
            icon: Badge(isLabelVisible: s.favorites.isNotEmpty, label: Text('${s.favorites.length}'), child: const Icon(Icons.favorite_border_rounded)),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: 'Sevimlilar',
          ),
          const NavigationDestination(icon: Icon(Icons.key_outlined), label: 'Egasiman'),
        ],
      ),
    );
  }
}
