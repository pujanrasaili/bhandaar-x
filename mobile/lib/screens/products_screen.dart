import 'dart:async';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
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
  int _requestId = 0; // lets us ignore slow, out-of-date responses

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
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
      if (!mounted || requestId != _requestId) return; // a newer search replaced this one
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

  // Wait 400 ms after the last keystroke so we don't call the API for every letter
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
      return _MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_products.isEmpty) {
      final filtering = _searchController.text.isNotEmpty || _lowStockOnly;
      return _MessageView(
        icon: Icons.inventory_2_outlined,
        message: filtering ? 'No products match your search.' : 'No products yet.',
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
  const _ProductCard({required this.product, required this.showCost, this.onTap});
  final Product product;
  final bool showCost;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    final text = Theme.of(context).textTheme;
    final hasCost = showCost && p.costPrice != null;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFDDE3EC)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    if (p.sku != null && p.sku!.isNotEmpty)
                      Text('SKU: ${p.sku}', style: text.bodySmall),
                    const SizedBox(height: 6),
                    Text(hasCost
                        ? 'Sell ${formatRs(p.sellingPrice)}  ·  Cost ${formatRs(p.costPrice!)}'
                        : 'Price ${formatRs(p.sellingPrice)}'),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${p.stockQty} ${p.unit}',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if (p.stockQty == 0)
                    const _StatusBadge(label: 'Out of stock')
                  else if (p.isLowStock)
                    const _StatusBadge(label: 'Low stock'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Status is shown with an icon and words, not colour alone
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.error),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: AppColors.error, fontSize: 12)),
        ],
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.icon, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.navy.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
