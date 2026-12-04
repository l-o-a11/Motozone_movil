import 'package:flutter/material.dart';
import 'screens/catalog_screen.dart';
import 'screens/explorer_screen.dart';
import 'screens/flame_moto_game_screen.dart';
import 'screens/home_screen.dart';
import 'state/moto_store.dart';
import 'theme/moto_theme.dart';
import 'widgets/cart_sheet.dart';
import 'widgets/fluid_background.dart';

void main() {
  runApp(const MotozoneApp());
}

class MotozoneApp extends StatefulWidget {
  const MotozoneApp({super.key});

  @override
  State<MotozoneApp> createState() => _MotozoneAppState();
}

class _MotozoneAppState extends State<MotozoneApp> {
  final MotoStore _store = MotoStore();

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MotoStoreProvider(
      store: _store,
      child: MaterialApp(
        title: 'Motozone 3D',
        debugShowCheckedModeBanner: false,
        theme: buildMotoTheme(),
        home: const MotozoneShell(),
      ),
    );
  }
}

class MotozoneShell extends StatefulWidget {
  const MotozoneShell({super.key});

  @override
  State<MotozoneShell> createState() => _MotozoneShellState();
}

class _MotozoneShellState extends State<MotozoneShell> {
  int _tabIndex = 0;
  bool _gameOpened = false;

  void _navigateToTab(int index) {
    setState(() {
      _tabIndex = index;
      if (index == 3) _gameOpened = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);

    final pages = [
      HomeScreen(onNavigateTab: _navigateToTab),
      const ExplorerScreen(),
      const CatalogScreen(),
      _gameOpened
          ? FlameMotoGameScreen(active: _tabIndex == 3)
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.two_wheeler, color: MotoColors.electricBlue),
            SizedBox(width: 8),
            Text('MOTOZONE 3D'),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Carrito',
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => showCartBottomSheet(context),
              ),
              if (store.totalCartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: MotoColors.electricBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${store.totalCartCount}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: FluidBackground(
        calmMode: _tabIndex == 1 || _tabIndex == 3,
        child: IndexedStack(
          index: _tabIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _navigateToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.touch_app_outlined),
            selectedIcon: Icon(Icons.touch_app),
            label: 'Moto 2D',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build),
            label: 'Repuestos',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_esports_outlined),
            selectedIcon: Icon(Icons.sports_esports),
            label: 'Juego',
          ),
        ],
      ),
    );
  }
}
