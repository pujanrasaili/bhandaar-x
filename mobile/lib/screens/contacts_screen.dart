import 'package:flutter/material.dart';

import 'customers_screen.dart';
import 'suppliers_screen.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({
    super.key,
    required this.isAdmin,
    required this.showSuppliers,
    required this.onSectionChanged,
  });

  final bool isAdmin;
  final bool showSuppliers;
  final ValueChanged<bool> onSectionChanged;

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) {
      return const CustomersScreen(embedded: true);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Customers'),
                  icon: Icon(Icons.people_outline),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Suppliers'),
                  icon: Icon(Icons.local_shipping_outlined),
                ),
              ],
              selected: {showSuppliers},
              onSelectionChanged: (selection) {
                onSectionChanged(selection.first);
              },
              showSelectedIcon: false,
            ),
          ),
        ),
        Expanded(
          child: showSuppliers
              ? const SuppliersScreen()
              : const CustomersScreen(embedded: true),
        ),
      ],
    );
  }
}
