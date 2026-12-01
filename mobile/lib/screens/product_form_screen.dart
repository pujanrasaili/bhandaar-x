import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';

/// Shows 180 instead of 180.0 when editing
String _numText(num? v) {
  if (v == null) return '';
  return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

// Validators mirror the API rules, so most mistakes are caught before any request
String? _requiredText(String? v, String label, {int max = 100}) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Enter $label';
  if (t.length > max) return '$label is too long';
  return null;
}

String? _amount(String? v, String label) {
  if (v == null || v.trim().isEmpty) return 'Enter $label';
  final n = double.tryParse(v.trim());
  if (n == null || n < 0) return 'Enter a valid amount';
  return null;
}

String? _wholeNumber(String? v, String label) {
  if (v == null || v.trim().isEmpty) return 'Enter $label';
  final n = int.tryParse(v.trim());
  if (n == null || n < 0) return 'Enter a whole number';
  return null;
}

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  /// null = add a new product, otherwise edit this one
  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();

  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _unit = TextEditingController(text: widget.product?.unit ?? 'pcs');
  late final _cost = TextEditingController(text: _numText(widget.product?.costPrice));
  late final _price = TextEditingController(text: _numText(widget.product?.sellingPrice));
  late final _low = TextEditingController(text: (widget.product?.lowStockAlert ?? 5).toString());
  final _opening = TextEditingController(text: '0');

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.product != null;

  @override
  void dispose() {
    for (final c in [_name, _sku, _unit, _cost, _price, _low, _opening]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final data = <String, dynamic>{
      'name': _name.text.trim(),
      'sku': _sku.text.trim(),
      'unit': _unit.text.trim(),
      'costPrice': double.parse(_cost.text.trim()),
      'sellingPrice': double.parse(_price.text.trim()),
      'lowStockAlert': int.parse(_low.text.trim()),
      // Stock itself is never edited here: it only changes through sales,
      // purchases and adjustments, so the history always adds up.
      if (!_isEdit) 'openingStock': int.parse(_opening.text.trim()),
    };

    try {
      if (_isEdit) {
        await _service.update(widget.product!.id, data);
      } else {
        await _service.create(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true); // tells the list to refresh
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  Future<void> _archive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Archive product?'),
        content: Text(
          '${widget.product!.name} will be hidden from the list. '
          'Its sales and stock history are kept.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archive')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.archive(widget.product!.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_saving,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(labelText: label, helperText: helper),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    const whole = TextInputType.number;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit product' : 'Add product')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 16)],
              _field(
                controller: _name,
                label: 'Product name',
                validator: (v) => _requiredText(v, 'a product name'),
              ),
              _field(
                controller: _sku,
                label: 'SKU / code (optional)',
                helper: 'Must be unique in your shop',
                validator: (v) => (v ?? '').trim().length > 50 ? 'SKU is too long' : null,
              ),
              _field(
                controller: _unit,
                label: 'Unit (pcs, kg, box...)',
                validator: (v) => _requiredText(v, 'a unit', max: 20),
              ),
              _field(
                controller: _cost,
                label: 'Cost price (Rs.)',
                keyboardType: decimal,
                validator: (v) => _amount(v, 'the cost price'),
              ),
              _field(
                controller: _price,
                label: 'Selling price (Rs.)',
                keyboardType: decimal,
                validator: (v) => _amount(v, 'the selling price'),
              ),
              _field(
                controller: _low,
                label: 'Low-stock alert at',
                keyboardType: whole,
                helper: 'You will see a warning at or below this quantity',
                validator: (v) => _wholeNumber(v, 'a quantity'),
              ),
              if (_isEdit)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Current stock: ${widget.product!.stockQty} ${widget.product!.unit}. '
                    'Stock changes through sales and purchases.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                _field(
                  controller: _opening,
                  label: 'Opening stock',
                  keyboardType: whole,
                  validator: (v) => _wholeNumber(v, 'the opening stock'),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : Text(_isEdit ? 'Save changes' : 'Add product'),
              ),
              if (_isEdit) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _saving ? null : _archive,
                  icon: const Icon(Icons.archive_outlined, color: AppColors.error),
                  label: const Text('Archive product', style: TextStyle(color: AppColors.error)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
