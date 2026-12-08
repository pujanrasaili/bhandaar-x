import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/product.dart';
import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/purchase_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';
import 'product_picker_screen.dart';

/// One product line in the purchase, with its own text fields
class _PurchaseLine {
  _PurchaseLine(this.product)
    : quantity = TextEditingController(text: '1'),
      unitCost = TextEditingController(text: numText(product.costPrice));

  final Product product;
  final TextEditingController quantity;
  final TextEditingController unitCost;

  int? get quantityValue => parseWhole(quantity.text);
  int? get costPaisa => parsePaisa(unitCost.text);
  int get linePaisa => (quantityValue ?? 0) * (costPaisa ?? 0);

  void dispose() {
    quantity.dispose();
    unitCost.dispose();
  }
}

String? _validateQuantity(String? v) {
  final n = parseWhole(v ?? '');
  if (n == null) return 'Whole number';
  if (n < 1) return 'At least 1';
  if (n > 1000000) return 'Too large';
  return null;
}

String? _validateCost(String? v) {
  final paisa = parsePaisa(v ?? '');
  if (paisa == null) return 'e.g. 120 or 120.50';
  if (paisa <= 0) return 'More than 0';
  return null;
}

class RecordPurchaseScreen extends StatefulWidget {
  const RecordPurchaseScreen({super.key, required this.supplier});
  final Supplier supplier;

  @override
  State<RecordPurchaseScreen> createState() => _RecordPurchaseScreenState();
}

class _RecordPurchaseScreenState extends State<RecordPurchaseScreen> {
  static const _uuid = Uuid();
  final _formKey = GlobalKey<FormState>();
  final _service = PurchaseService();
  final _paid = TextEditingController(text: '0');
  final List<_PurchaseLine> _lines = [];

  bool _saving = false;
  String? _error;
  String? _requestId;
  String? _lastSignature;

  int get _totalPaisa => _lines.fold(0, (sum, l) => sum + l.linePaisa);
  int get _paidPaisa => parsePaisa(_paid.text) ?? 0;

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    _paid.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    final product = await Navigator.push<Product>(
      context,
      MaterialPageRoute(builder: (_) => const ProductPickerScreen()),
    );
    if (product == null || !mounted) return;
    if (_lines.any((l) => l.product.id == product.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} is already in the list')),
      );
      return;
    }
    setState(() => _lines.add(_PurchaseLine(product)));
  }

  void _removeLine(int index) {
    final line = _lines.removeAt(index);
    setState(() {});
    // Dispose after the frame, once the removed fields have left the screen
    WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_lines.isEmpty) {
      setState(() => _error = 'Add at least one product.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final lines = [
      for (final l in _lines)
        PurchaseLineInput(
          productId: l.product.id,
          quantity: l.quantityValue!,
          unitCostPaisa: l.costPaisa!,
        ),
    ];

    // Same idea as the payment screen: retrying an unchanged purchase reuses
    // its request id (never recorded twice); any change gets a fresh id.
    final signature =
        '${widget.supplier.id}|$_paidPaisa|'
        '${lines.map((l) => '${l.productId}:${l.quantity}:${l.unitCostPaisa}').join(',')}';
    if (signature != _lastSignature) {
      _requestId = _uuid.v4();
      _lastSignature = signature;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await _service.create(
        supplierId: widget.supplier.id,
        requestId: _requestId!,
        lines: lines,
        paidPaisa: _paidPaisa,
      );
      DataSignals.notifyProductsChanged(); // stock and cost prices changed
      if (!mounted) return;
      Navigator.pop(context, result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    }
  }

  Widget _lineCard(int index) {
    final line = _lines[index];
    final p = line.product;
    final text = Theme.of(context).textTheme;

    return Card(
      key: ValueKey(p.id),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.name,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _saving ? null : () => _removeLine(index),
                ),
              ],
            ),
            Text(
              'In stock now: ${p.stockQty} ${p.unit}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: line.quantity,
                      enabled: !_saving,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      validator: _validateQuantity,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: line.unitCost,
                      enabled: !_saving,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Cost each (Rs.)',
                      ),
                      validator: _validateCost,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  'Line total ${formatRs(line.linePaisa / 100)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final duePaisa = _totalPaisa > _paidPaisa ? _totalPaisa - _paidPaisa : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Record purchase')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          // Column inside a scroll view builds every field, so all of them are validated
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Supplier: ${widget.supplier.name}',
                  style: text.titleMedium,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _lines.length; i++) _lineCard(i),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _addProduct,
                  icon: const Icon(Icons.add),
                  label: const Text('Add product'),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 16)),
                    Text(
                      formatRs(_totalPaisa / 100),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _paid,
                  enabled: !_saving,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Paid now (Rs.)',
                    helperText: 'Leave 0 if you are buying on credit',
                  ),
                  validator: (v) {
                    final paisa = parsePaisa(v ?? '');
                    if (paisa == null) return 'Enter 0 or an amount';
                    if (paisa > _totalPaisa) return 'More than the total';
                    return null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(
                  'Still due to supplier: ${formatRs(duePaisa / 100)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Stock goes up when you confirm. The cost you enter becomes the '
                  "product's new cost price, so profit uses your latest cost.",
                  style: text.bodySmall,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Confirm purchase'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
