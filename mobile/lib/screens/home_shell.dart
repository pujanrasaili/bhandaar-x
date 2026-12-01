import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../services/auth_service.dart';
import '../widgets/placeholder_tab.dart';
import 'products_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.isAdmin});
  final bool isAdmin;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _TabItem {
  const _TabItem(this.label, this.icon, this.selectedIcon, this.page);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // Admin gets an extra Home tab. Staff only see what they need to sell.
  late final List<_TabItem> _tabs = [
    if (widget.isAdmin)
      const _TabItem(
        'Home',
        Icons.dashboard_outlined,
        Icons.dashboard,
        PlaceholderTab(
          icon: Icons.insights_outlined,
          title: 'Daily summary',
          message: "Today's sales, profit and low-stock items will appear here.",
        ),
      ),
    const _TabItem('Products', Icons.inventory_2_outlined, Icons.inventory_2, ProductsScreen()),
    const _TabItem(
      'Sell',
      Icons.point_of_sale_outlined,
      Icons.point_of_sale,
      PlaceholderTab(
        icon: Icons.shopping_cart_outlined,
        title: 'Sell',
        message: 'The sales screen is the next feature.',
      ),
    ),
  ];

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[_index].label),
        actions: [
          IconButton(tooltip: 'Log out', icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      // IndexedStack keeps each tab's state when you switch tabs
      body: IndexedStack(index: _index, children: [for (final t in _tabs) t.page]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
