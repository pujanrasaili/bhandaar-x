import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../models/customer.dart';
import '../models/supplier.dart' show paymentMethods;
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/sale_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';
import '../widgets/message_view.dart';
import '../widgets/quantity_dialog.dart';
import '../widgets/transaction_panel.dart';
import 'customers_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.cart});

  final Cart cart;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _service = SaleService();

  late final _discount = TextEditingController(
    text: (widget.cart.discountRateBps ?? widget.cart.discountPaisa) == 0
        ? ''
        : numText(
            (widget.cart.discountRateBps ?? widget.cart.discountPaisa) / 100,
          ),
  );

  bool _saving = false;
  bool _awaitingConfirmation = false;
  bool get _locked => _saving || _awaitingConfirmation;
  String? _error;

  @override
  void dispose() {
    _discount.dispose();
    super.dispose();
  }

  int? get _enteredDiscount {
    if (_discount.text.trim().isEmpty) return 0;
    return parsePaisa(_discount.text);
  }

  bool get _percentageMode => widget.cart.discountRateBps != null;

  String? get _discountError {
    if (widget.cart.totalPaisa > 9999999999) {
      return 'Sale subtotal is too large';
    }
    final amount = _enteredDiscount;

    if (amount == null || amount < 0) {
      return 'Enter a valid amount with up to 2 decimals';
    }

    if (_percentageMode) {
      return amount > 10000 ? 'Percentage cannot exceed 100%' : null;
    }

    if (amount > 9999999999) {
      return 'Discount is too large';
    }

    if (amount > widget.cart.totalPaisa) {
      return 'Discount cannot exceed subtotal';
    }

    return null;
  }

  void _discountChanged(String value) {
    final amount = _enteredDiscount;

    if (amount != null && amount >= 0) {
      if (_percentageMode && amount <= 10000) {
        widget.cart.setDiscountRateBps(amount);
      } else if (!_percentageMode && amount <= 9999999999) {
        widget.cart.setDiscountPaisa(amount);
      }
    }

    setState(() => _error = null);
  }

  void _setDiscountMode(bool percentage) {
    if (_percentageMode == percentage) return;

    _discount.clear();

    if (percentage) {
      widget.cart.setDiscountRateBps(0);
    } else {
      widget.cart.setDiscountPaisa(0);
    }

    setState(() => _error = null);
  }

  Future<void> _selectCustomer() async {
    final customer = await Navigator.push<Customer>(
      context,
      MaterialPageRoute(
        builder: (_) => const CustomersScreen(selectionMode: true),
      ),
    );

    if (!mounted || customer == null) return;

    widget.cart.setCustomer(customer);
    setState(() => _error = null);
  }

  Future<void> _editQuantity(CartLine line) async {
    final quantity = await showQuantityDialog(
      context,
      productName: line.product.name,
      current: line.quantity,
      maximum: line.product.stockQty,
    );

    if (!mounted || quantity == null) return;

    widget.cart.setQuantity(line.product.id, quantity);
  }

  Future<void> _confirm() async {
    final cart = widget.cart;

    if (_saving || cart.isEmpty || _discountError != null) {
      return;
    }

    FocusScope.of(context).unfocus();

    if (_percentageMode) {
      cart.setDiscountRateBps(_enteredDiscount!);
    } else {
      cart.setDiscountPaisa(_enteredDiscount!);
    }

    if (cart.payablePaisa > 0 && cart.paymentMethod == null) {
      setState(() => _error = 'Select a payment method');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final result = await _service.create(cart);

      if (!mounted) return;

      cart.clear();

      DataSignals.notifyProductsChanged();

      setState(() => _saving = false);

      Navigator.pop(context, result);
    } on ApiException catch (e) {
      if (!mounted) return;

      if (e.status == 400) {
        DataSignals.notifyProductsChanged();
      }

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
        _error = 'The sale result could not be confirmed.';
      });
    }
  }

  Future<void> _leaveUnconfirmed() async {
    if (_saving || !_awaitingConfirmation) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave unconfirmed sale?'),
        content: const Text(
          'This clears the on-screen cart, not any sale already recorded. Check Sales history and confirm the outcome before entering the goods again.',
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
    widget.cart.clear();
    DataSignals.notifyProductsChanged();
    Navigator.pop(context);
  }

  Widget _amountRow(String label, String value, {bool emphasized = false}) {
    return TransactionAmountRow(
      label: label,
      value: value,
      emphasized: emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_locked,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Review sale'),
          automaticallyImplyLeading: !_locked,
        ),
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

              final valid = _discountError == null && cart.hasValidDiscount;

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
                        Text(
                          '${cart.itemCount} items',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        for (final line in cart.lines)
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 0,
                            color: scheme.surface,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    line.product.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${formatRs(line.product.sellingPrice)} each',
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Remove one',
                                        onPressed: _locked
                                            ? null
                                            : () => cart.setQuantity(
                                                line.product.id,
                                                line.quantity - 1,
                                              ),
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                        ),
                                      ),
                                      OutlinedButton(
                                        onPressed: _locked
                                            ? null
                                            : () => _editQuantity(line),
                                        child: Text(
                                          '${line.quantity}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Add one',
                                        onPressed:
                                            _locked ||
                                                line.quantity >=
                                                    line.product.stockQty ||
                                                line.quantity >= 1000000
                                            ? null
                                            : () => cart.setQuantity(
                                                line.product.id,
                                                line.quantity + 1,
                                              ),
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                        ),
                                      ),
                                      const Spacer(),
                                      Flexible(
                                        child: Text(
                                          formatRs(line.linePaisa / 100),
                                          textAlign: TextAlign.end,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'Customer',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Card(
                          elevation: 0,
                          color: scheme.surface,
                          child: ListTile(
                            leading: const Icon(Icons.person_outline),
                            title: Text(
                              cart.customer?.name ?? 'Walk-in customer',
                            ),
                            subtitle: Text(
                              cart.customer == null
                                  ? 'Select or add a customer'
                                  : cart.customer!.phone ??
                                        'Registered customer',
                            ),
                            onTap: _locked ? null : _selectCustomer,
                            trailing: cart.customer == null
                                ? const Icon(Icons.chevron_right)
                                : IconButton(
                                    tooltip: 'Use walk-in customer',
                                    onPressed: _locked
                                        ? null
                                        : () => cart.setCustomer(null),
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Discount type',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Fixed (Rs.)'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Percentage'),
                            ),
                          ],
                          selected: {_percentageMode},
                          onSelectionChanged: _locked
                              ? null
                              : (values) => _setDiscountMode(values.first),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _discount,
                          enabled: !_locked,
                          maxLength: 11,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: _discountChanged,
                          decoration: InputDecoration(
                            labelText: _percentageMode
                                ? 'Discount percentage'
                                : 'Discount amount (optional)',
                            prefixText: _percentageMode ? null : 'Rs. ',
                            suffixText: _percentageMode ? '%' : null,
                            prefixIcon: const Icon(Icons.discount_outlined),
                            counterText: '',
                            errorText: _discountError,
                          ),
                        ),
                        if (_percentageMode) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final percent in [0, 5, 10, 15, 20, 25])
                                ChoiceChip(
                                  label: Text('$percent%'),
                                  selected: _enteredDiscount == percent * 100,
                                  onSelected: _locked
                                      ? null
                                      : (_) {
                                          _discount.text = '$percent';
                                          _discountChanged(_discount.text);
                                        },
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (valid && cart.payablePaisa > 0) ...[
                          Text(
                            'Payment method',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final entry in paymentMethods.entries)
                                PaymentMethodChip(
                                  method: entry.key,
                                  label: Text(entry.value),
                                  selected: cart.paymentMethod == entry.key,
                                  onSelected: _locked
                                      ? null
                                      : (_) {
                                          cart.setPaymentMethod(entry.key);
                                          setState(() => _error = null);
                                        },
                                ),
                            ],
                          ),
                          if (cart.paymentMethod == null)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Select how the payment was received.',
                              ),
                            ),
                        ] else if (valid)
                          const Text('No payment required.'),
                      ],
                    ),
                  ),
                  if (MediaQuery.viewInsetsOf(context).bottom == 0 || _locked)
                    TransactionPanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _amountRow('Subtotal', formatRs(cart.total)),
                          _amountRow(
                            _percentageMode
                                ? 'Discount (${numText((cart.discountRateBps ?? 0) / 100)}%)'
                                : 'Discount',
                            valid ? '- ${formatRs(cart.discountAmount)}' : '--',
                          ),
                          const Divider(),
                          _amountRow(
                            'Total payable',
                            valid ? formatRs(cart.payable) : '--',
                            emphasized: true,
                          ),
                          if (_awaitingConfirmation) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Sale status unknown. Reconnect and retry the same sale.',
                              style: TextStyle(color: scheme.error),
                            ),
                            TextButton(
                              onPressed: _saving ? null : _leaveUnconfirmed,
                              child: const Text('Leave to check history'),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TransactionAction(
                            onPressed:
                                _saving ||
                                    !valid ||
                                    (cart.payablePaisa > 0 &&
                                        cart.paymentMethod == null)
                                ? null
                                : _confirm,
                            busy: _saving,
                            label: _awaitingConfirmation
                                ? 'Retry same sale'
                                : 'Confirm sale',
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
