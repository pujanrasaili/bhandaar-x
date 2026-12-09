import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../services/auth_service.dart';
import '../widgets/floating_navigation_bar.dart';
import 'contacts_screen.dart';
import 'dashboard_screen.dart';
import 'products_screen.dart';
import 'sales_screen.dart';
import 'sell_screen.dart';
import 'settings_screen.dart';
import 'staff_screen.dart';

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
  bool _showSuppliers = false;

  late final List<_TabItem> _tabs = [
    if (widget.isAdmin)
      _TabItem(
        'Home',
        Icons.dashboard_outlined,
        Icons.dashboard,
        DashboardScreen(
          onGoodsIn: () => _openContacts(suppliers: true),
          onGoodsOut: () => _selectTab('Sell'),
          onProducts: () => _selectTab('Products'),
          onContacts: () => _openContacts(),
        ),
      ),
    const _TabItem(
      'Sell',
      Icons.point_of_sale_outlined,
      Icons.point_of_sale,
      SellScreen(),
    ),
    _TabItem(
      widget.isAdmin ? 'Sales' : 'My sales',
      Icons.receipt_long_outlined,
      Icons.receipt_long,
      const SalesScreen(),
    ),
    const _TabItem(
      'Products',
      Icons.inventory_2_outlined,
      Icons.inventory_2,
      ProductsScreen(),
    ),
    const _TabItem(
      'Contacts',
      Icons.people_outline,
      Icons.people,
      SizedBox.shrink(),
    ),
  ];

  void _selectTab(String label) {
    final index = _tabs.indexWhere((tab) => tab.label == label);

    if (index < 0) return;

    FocusScope.of(context).unfocus();
    setState(() => _index = index);
  }

  void _openContacts({bool suppliers = false}) {
    final index = _tabs.indexWhere((tab) => tab.label == 'Contacts');

    if (index < 0) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _showSuppliers = widget.isAdmin && suppliers;
      _index = index;
    });
  }

  Future<void> _logout() async {
    await AuthService().logout();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  void _openPage(Widget page) {
    Navigator.pop(context);

    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _pageAt(int index) {
    final tab = _tabs[index];

    if (tab.label == 'Contacts') {
      if (_index != index) {
        return const SizedBox.shrink();
      }

      return ContactsScreen(
        isAdmin: widget.isAdmin,
        showSuppliers: _showSuppliers,
        onSectionChanged: (value) {
          FocusScope.of(context).unfocus();
          setState(() => _showSuppliers = value);
        },
      );
    }

    return tab.page;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(
          _tabs[_index].label == 'Home' ? 'BhandaarX' : _tabs[_index].label,
        ),
      ),
      drawer: _buildDrawer(),
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            HeroMode(enabled: _index == i, child: _pageAt(i)),
        ],
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : FloatingNavigationBar(
              enableBlur: true,
              selectedIndex: _index,
              onDestinationSelected: (index) {
                _selectTab(_tabs[index].label);
              },
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: tab.label,
                  ),
              ],
            ),
    );
  }

  Widget _buildDrawer() {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.85, -0.75),
                  radius: 1.35,
                  colors: [
                    Color(0xFF255B66),
                    Color(0xFF16283E),
                    Color(0xFF101828),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 34,
                    color: Color(0xFF5EEAD4),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'BhandaarX',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.isAdmin ? 'Business Owner' : 'Staff Account',
                    style: const TextStyle(color: Color(0xFFBCC9DB)),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < _tabs.length; i++)
              ListTile(
                leading: Icon(_tabs[i].icon),
                title: Text(_tabs[i].label),
                selected: i == _index,
                selectedColor: scheme.primary,
                onTap: () {
                  Navigator.pop(context);
                  _selectTab(_tabs[i].label);
                },
              ),
            const Divider(),
            if (widget.isAdmin)
              ListTile(
                leading: const Icon(Icons.manage_accounts_outlined),
                title: const Text('Staff Accounts'),
                onTap: () => _openPage(const StaffScreen()),
              ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () => _openPage(const SettingsScreen()),
            ),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text('Log Out', style: TextStyle(color: scheme.error)),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
          ],
        ),
      ),
    );
  }
}
