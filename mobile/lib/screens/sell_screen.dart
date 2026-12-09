import 'dart:async';

import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/product_service.dart';
import '../services/sale_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';
import '../widgets/status_badge.dart';
import 'cart_screen.dart';
import '../widgets/quantity_dialog.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _service = ProductService();
  final _cart = Cart();
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Product> _products = [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _cart.addListener(_onCartChanged);
    DataSignals.productsChanged.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _cart.removeListener(_onCartChanged);
    _cart.dispose();
    DataSignals.productsChanged.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onCartChanged() => setState(() {});
  void _onDataChanged() => _load();

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.list(search: _searchController.text);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _products = items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _add(Product p) {
    if (!_cart.add(p)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Only ${p.stockQty} ${p.unit} of ${p.name} in stock'),
        ),
      );
    }
  }

  Future<void> _openCart() async {
    final result = await Navigator.push<SaleResult>(
      context,
      MaterialPageRoute(builder: (_) => CartScreen(cart: _cart)),
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.duplicate
              ? 'This sale was already recorded.'
              : 'Sale recorded: ${formatRs(result.total)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: _cart.isEmpty
          ? null
          : _CartBar(cart: _cart, onOpen: _openCart),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search product to sell',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _load();
                        },
                      ),
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_products.isEmpty) {
      return const MessageView(
        icon: Icons.search_off,
        message: 'No products found.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: _products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final p = _products[i];
          return _SellRow(
            product: p,
            quantity: _cart.quantityOf(p.id),
            onAdd: () => _add(p),
            onChange: (q) => _cart.setQuantity(p.id, q),
          );
        },
      ),
    );
  }
}

class _SellRow extends StatelessWidget {
  const _SellRow({
    required this.product,
    required this.quantity,
    required this.onAdd,
    required this.onChange,
  });
  final Product product;
  final int quantity;
  final VoidCallback onAdd;
  final void Function(int) onChange;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final outOfStock = p.stockQty == 0;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatRs(p.sellingPrice)}  ·  ${p.stockQty} ${p.unit} in stock',
                  ),
                  if (outOfStock) ...[
                    const SizedBox(height: 6),
                    const StatusBadge(label: 'Out of stock'),
                  ] else if (p.isLowStock) ...[
                    const SizedBox(height: 6),
                    const StatusBadge(label: 'Low stock'),
                  ],
                ],
              ),
            ),
            if (!outOfStock)
              quantity == 0
                  ? FilledButton.tonal(
                      onPressed: onAdd,
                      child: const Text('Add'),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Remove one',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => onChange(quantity - 1),
                        ),
                        OutlinedButton(
                          onPressed: () async {
                            final value = await showQuantityDialog(
                              context,
                              productName: p.name,
                              current: quantity,
                              maximum: p.stockQty,
                            );

                            if (!context.mounted || value == null) {
                              return;
                            }

                            onChange(value);
                          },
                          child: Text(
                            '$quantity',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add one',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: onAdd,
                        ),
                      ],
                    ),
          ],
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.cart, required this.onOpen});
  final Cart cart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: ElevatedButton.icon(
        onPressed: onOpen,
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
        icon: const Icon(Icons.shopping_cart_outlined),
        label: Text(
          'View cart · ${cart.itemCount} items · ${formatRs(cart.total)}',
        ),
      ),
    );
  }
}
