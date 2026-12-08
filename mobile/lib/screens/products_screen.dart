import 'dart:async';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/product_service.dart';
import '../services/session.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';
import '../widgets/status_badge.dart';
import 'product_form_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _service = ProductService();
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Product> _products = [];
  bool _loading = true;
  bool _lowStockOnly = false;
  String? _error;
  int _requestId = 0;

  void _onDataChanged() => _load();

  @override
  void initState() {
    super.initState();
    DataSignals.productsChanged.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    DataSignals.productsChanged.removeListener(_onDataChanged);
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.list(
        search: _searchController.text,
        lowStockOnly: _lowStockOnly,
      );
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

  Future<void> _openForm([Product? product]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Session.isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name or SKU',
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Low stock only'),
                selected: _lowStockOnly,
                onSelected: (value) {
                  setState(() => _lowStockOnly = value);
                  _load();
                },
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
      final filtering = _searchController.text.isNotEmpty || _lowStockOnly;
      return MessageView(
        icon: Icons.inventory_2_outlined,
        message: filtering
            ? 'No products match your search.'
            : 'No products yet.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: _products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final p = _products[i];
          return _ProductCard(
            product: p,
            showCost: Session.isAdmin,
            onTap: Session.isAdmin ? () => _openForm(p) : null,
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.showCost,
    this.onTap,
  });

  final Product product;
  final bool showCost;
  final VoidCallback? onTap;

  Widget _thumbnail(Product p) {
    if (p.imageUrl != null && p.imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          p.imageUrl!,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackThumb(),
        ),
      );
    }
    return _fallbackThumb();
  }

  Widget _fallbackThumb() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.inventory_2_outlined, size: 22),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = product;
    final text = Theme.of(context).textTheme;
    final hasCost = showCost && p.costPrice != null;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _thumbnail(p),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (p.sku != null && p.sku!.isNotEmpty)
                      Text('SKU: ${p.sku}', style: text.bodySmall),
                    const SizedBox(height: 6),
                    Text(
                      hasCost
                          ? 'Sell ${formatRs(p.sellingPrice)}  ·  Cost ${formatRs(p.costPrice!)}'
                          : 'Price ${formatRs(p.sellingPrice)}',
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${p.stockQty} ${p.unit}',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (p.stockQty == 0)
                    const StatusBadge(label: 'Out of stock')
                  else if (p.isLowStock)
                    const StatusBadge(label: 'Low stock'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
