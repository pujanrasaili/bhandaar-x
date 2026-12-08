import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/sale_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';
import '../widgets/message_view.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.cart});
  final Cart cart;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _service = SaleService();
  final _customer = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _customer.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await _service.create(
        widget.cart,
        customer: _customer.text,
      );
      widget.cart.clear();
      DataSignals.notifyProductsChanged(); // stock changed: refresh the lists
      if (!mounted) return;
      Navigator.pop(context, result);
    } on ApiException catch (e) {
      if (!mounted) return;
      // Stock may have changed under us (another phone sold it): refresh the list behind
      if (e.status == 400) DataSignals.notifyProductsChanged();
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review sale')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.cart,
          builder: (context, _) {
            final cart = widget.cart;
            if (cart.isEmpty) {
              return const MessageView(
                icon: Icons.shopping_cart_outlined,
                message: 'The cart is empty.',
              );
            }
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_error != null) ...[
                        ErrorBanner(message: _error!),
                        const SizedBox(height: 12),
                      ],
                      for (final line in cart.lines)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          elevation: 0,
                          color: Theme.of(context).colorScheme.surface,
                          child: ListTile(
                            title: Text(line.product.name),
                            subtitle: Text(
                              '${formatRs(line.product.sellingPrice)} each  ·  '
                              '${formatRs(line.linePaisa / 100)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Remove one',
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: _saving
                                      ? null
                                      : () => cart.setQuantity(
                                          line.product.id,
                                          line.quantity - 1,
                                        ),
                                ),
                                Text(
                                  '${line.quantity}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Add one',
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: _saving
                                      ? null
                                      : () => cart.setQuantity(
                                          line.product.id,
                                          line.quantity + 1,
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _customer,
                        enabled: !_saving,
                        maxLength: 100,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Customer name (optional)',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 16)),
                          Text(
                            formatRs(cart.total),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _saving ? null : _confirm,
                        child: _saving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Confirm sale'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
