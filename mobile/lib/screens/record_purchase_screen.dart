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
import '../widgets/transaction_panel.dart';
import 'product_picker_screen.dart';
import 'product_form_screen.dart';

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

enum _PaymentStatus { unpaid, partial, full }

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

  _PaymentStatus _paymentStatus = _PaymentStatus.unpaid;
  String? _paymentMethod;

  bool _saving = false;
  bool _awaitingConfirmation = false;
  bool get _locked => _saving || _awaitingConfirmation;
  String? _error;
  String? _requestId;
  String? _lastSignature;

  int get _totalPaisa => _lines.fold(0, (sum, l) => sum + l.linePaisa);
  int get _paidPaisa => switch (_paymentStatus) {
    _PaymentStatus.unpaid => 0,
    _PaymentStatus.partial => parsePaisa(_paid.text) ?? 0,
    _PaymentStatus.full => _totalPaisa,
  };

  void _changePaymentStatus(_PaymentStatus status) {
    setState(() {
      _paymentStatus = status;
      _error = null;

      if (status == _PaymentStatus.unpaid) {
        _paymentMethod = null;
      }
    });
  }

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

  Future<void> _addNewProduct() async {
    FocusScope.of(context).unfocus();

    final product = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProductFormScreen(purchaseSupplierId: widget.supplier.id),
      ),
    );

    if (product == null || !mounted) return;

    setState(() {
      _lines.add(_PurchaseLine(product));
      _error = null;
    });

    DataSignals.notifyProductsChanged();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} added to this purchase')),
    );
  }

  void _removeLine(int index) {
    final line = _lines.removeAt(index);
    setState(() {});
    // Dispose after the frame, once the removed fields have left the screen
    WidgetsBinding.instance.addPostFrameCallback((_) => line.dispose());
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (_lines.isEmpty) {
      setState(() => _error = 'Add at least one product.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_totalPaisa <= 0 || _totalPaisa > 9999999999) {
      setState(() => _error = 'Invalid purchase total.');
      return;
    }

    if (_paidPaisa < 0 || _paidPaisa > _totalPaisa) {
      setState(() => _error = 'Invalid payment amount.');
      return;
    }

    if (_paidPaisa > 0 && _paymentMethod == null) {
      setState(() => _error = 'Select a payment method.');
      return;
    }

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
        '${_paidPaisa > 0 ? _paymentMethod : ""}|'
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
        paymentMethod: _paidPaisa > 0 ? _paymentMethod : null,
      );
      DataSignals.notifyProductsChanged(); // stock and cost prices changed
      if (!mounted) return;
      Navigator.pop(context, result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _awaitingConfirmation =
            _awaitingConfirmation || e.status == null || (e.status ?? 0) >= 500;
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _awaitingConfirmation = true;
        _saving = false;
        _error = 'The purchase result could not be confirmed.';
      });
    }
  }

  Future<void> _leaveUnconfirmed() async {
    if (_saving || !_awaitingConfirmation) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave unconfirmed purchase?'),
        content: const Text(
          'This discards the on-screen purchase draft, not any transaction already recorded. Check supplier history and stock before entering it again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave and check'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    DataSignals.notifyProductsChanged();
    Navigator.pop(context);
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
                  onPressed: _locked ? null : () => _removeLine(index),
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
                      enabled: !_locked,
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
                      enabled: !_locked,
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

    return PopScope(
      canPop: !_locked,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Record purchase'),
          automaticallyImplyLeading: !_locked,
        ),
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
                    onPressed: _locked ? null : _addProduct,
                    icon: const Icon(Icons.add),
                    label: const Text('Select existing product'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _locked ? null : _addNewProduct,
                    icon: const Icon(Icons.add_box_outlined),
                    label: const Text('Create new product'),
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
                  Text('Payment status', style: text.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final status in _PaymentStatus.values)
                        ChoiceChip(
                          label: Text(switch (status) {
                            _PaymentStatus.full => 'Fully paid',
                            _PaymentStatus.partial => 'Partially paid',
                            _PaymentStatus.unpaid => 'Unpaid / Credit',
                          }),
                          selected: _paymentStatus == status,
                          onSelected: _locked
                              ? null
                              : (_) => _changePaymentStatus(status),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_paymentStatus == _PaymentStatus.partial)
                    TextFormField(
                      controller: _paid,
                      enabled: !_locked,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Paid now (Rs.)',
                        helperText: 'Enter the amount paid today',
                      ),
                      validator: (value) {
                        final amount = parsePaisa(value ?? '');

                        if (amount == null || amount <= 0) {
                          return 'Enter an amount above zero';
                        }

                        if (amount >= _totalPaisa) {
                          return 'Must be less than the total';
                        }

                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    )
                  else
                    Text(
                      'Paid now: ${formatRs(_paidPaisa / 100)}',
                      style: text.titleMedium,
                    ),
                  if (_paidPaisa > 0) ...[
                    const SizedBox(height: 20),
                    Text('Payment method', style: text.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final method in paymentMethods.entries)
                          PaymentMethodChip(
                            method: method.key,
                            label: Text(method.value),
                            selected: _paymentMethod == method.key,
                            onSelected: _locked
                                ? null
                                : (_) {
                                    setState(() {
                                      _paymentMethod = method.key;
                                      _error = null;
                                    });
                                  },
                          ),
                      ],
                    ),
                    if (_paymentMethod == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Select how the supplier was paid.'),
                      ),
                  ],
                  const SizedBox(height: 16),
                  TransactionPanel(
                    inset: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Purchase summary', style: text.titleMedium),
                        const SizedBox(height: 8),
                        TransactionAmountRow(
                          label: 'Purchase total',
                          value: formatRs(_totalPaisa / 100),
                        ),
                        TransactionAmountRow(
                          label: 'Paid now',
                          value: formatRs(_paidPaisa / 100),
                        ),
                        const Divider(),
                        TransactionAmountRow(
                          label: 'Still due to supplier',
                          value: formatRs(duePaisa / 100),
                          emphasized: true,
                          amountColor: duePaisa > 0
                              ? (Theme.of(context).brightness == Brightness.dark
                                    ? const Color(0xFFFFCC80)
                                    : const Color(0xFF92400E))
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Stock goes up when you confirm. The cost you enter becomes the '
                    "product's new cost price, so profit uses your latest cost.",
                    style: text.bodySmall,
                  ),
                  if (_awaitingConfirmation) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Purchase status unknown. Reconnect and retry the same purchase. Do not record it again elsewhere.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    TextButton(
                      onPressed: _saving ? null : _leaveUnconfirmed,
                      child: const Text('Leave to check history'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TransactionAction(
                    onPressed:
                        _saving ||
                            _lines.isEmpty ||
                            (_paidPaisa > 0 && _paymentMethod == null)
                        ? null
                        : _submit,
                    busy: _saving,
                    label: _awaitingConfirmation
                        ? 'Retry same purchase'
                        : 'Confirm purchase',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
