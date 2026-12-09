import 'dart:async';

import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/product_service.dart';
import '../services/sale_service.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';
import '../widgets/status_badge.dart';
import 'cart_screen.dart';
import '../widgets/quantity_dialog.dart';
import '../widgets/transaction_panel.dart';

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
      extendBody: true,
      bottomNavigationBar:
          _cart.isEmpty || MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: _CartBar(cart: _cart, onOpen: _openCart),
            ),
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
          Expanded(child: Builder(builder: _buildBody)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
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
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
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
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final outOfStock = p.stockQty == 0;
    final canAdd = !outOfStock && quantity < p.stockQty && quantity < 1000000;
    final imageUrl = p.imageUrl;
    final fallback = Container(
      color: scheme.secondaryContainer,
      alignment: Alignment.center,
      child: Icon(
        Icons.inventory_2_outlined,
        color: scheme.onSecondaryContainer,
      ),
    );
    final thumbnail = SizedBox(
      width: 48,
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: imageUrl == null || imageUrl.isEmpty
            ? fallback
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(p.name, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          formatRs(p.sellingPrice),
          style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary),
        ),
        Text(
          '${p.stockQty} ${p.unit} in stock',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (outOfStock || p.isLowStock) ...[
          const SizedBox(height: 5),
          StatusBadge(label: outOfStock ? 'Out of stock' : 'Low stock'),
        ],
      ],
    );
    final add = FilledButton.tonalIcon(
      onPressed: canAdd ? onAdd : null,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Add'),
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final inline =
                constraints.maxWidth >= 280 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    thumbnail,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                    if (inline && quantity == 0 && !outOfStock) ...[
                      const SizedBox(width: 8),
                      add,
                    ],
                  ],
                ),
                if (!inline && quantity == 0 && !outOfStock) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: add),
                ],
                if (quantity > 0) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Remove one',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => onChange(quantity - 1),
                        ),
                        OutlinedButton(
                          onPressed: outOfStock
                              ? null
                              : () async {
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
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add one',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: canAdd ? onAdd : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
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
    return TransactionPanel(
      child: TransactionAction(
        onPressed: onOpen,
        label:
            'Review sale · ${cart.itemCount} items · ${formatRs(cart.payable)}',
        icon: Icons.shopping_cart_outlined,
      ),
    );
  }
}
