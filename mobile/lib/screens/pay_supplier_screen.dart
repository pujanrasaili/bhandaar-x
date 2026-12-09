import 'package:flutter/material.dart';

import '../widgets/transaction_panel.dart';

import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/supplier_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';

class PaySupplierScreen extends StatefulWidget {
  const PaySupplierScreen({super.key, required this.supplier});
  final Supplier supplier;

  @override
  State<PaySupplierScreen> createState() => _PaySupplierScreenState();
}

class _PaySupplierScreenState extends State<PaySupplierScreen> {
  static const _uuid = Uuid();
  final _formKey = GlobalKey<FormState>();
  final _service = SupplierService();
  final _amount = TextEditingController();
  final _note = TextEditingController();

  String _method = 'CASH';
  bool _saving = false;
  bool _awaitingConfirmation = false;
  bool get _locked => _saving || _awaitingConfirmation;
  String? _error;
  String? _requestId;
  String? _lastSignature;

  int get _duePaisa => widget.supplier.balancePaisa;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  // Same rules as the server, so mistakes are caught before any request
  String? _validateAmount(String? v) {
    final paisa = parsePaisa(v ?? '');
    if (paisa == null) return 'Enter an amount, for example 500 or 500.50';
    if (paisa <= 0) return 'Amount must be more than zero';
    if (paisa > _duePaisa) {
      return 'More than the amount due (${formatRs(_duePaisa / 100)})';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final paisa = parsePaisa(_amount.text)!;
    final note = _note.text.trim();

    // One request id per distinct payment. Retrying the SAME payment after a
    // timeout reuses it, so the server can never record it twice. Changing
    // the amount, method or note makes it a different payment: new id.
    final signature = '$paisa|$_method|$note';
    if (signature != _lastSignature) {
      _requestId = _uuid.v4();
      _lastSignature = signature;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final duplicate = await _service.pay(
        supplierId: widget.supplier.id,
        requestId: _requestId!,
        amountPaisa: paisa,
        method: _method,
        note: note,
      );
      if (!mounted) return;
      Navigator.pop(context, duplicate);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
        _awaitingConfirmation =
            _awaitingConfirmation || e.status == null || (e.status ?? 0) >= 500;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _awaitingConfirmation = true;
        _error = 'The payment result could not be confirmed.';
      });
    }
  }

  Future<void> _leaveUnconfirmed() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave unconfirmed payment?'),
        content: const Text(
          'Check supplier history before entering this payment again. Leaving does not undo any payment already recorded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Check history'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_locked,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pay supplier'),
          automaticallyImplyLeading: !_locked,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 16),
                ],
                TransactionPanel(
                  inset: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(widget.supplier.name, style: text.titleLarge),
                      const SizedBox(height: 12),
                      TransactionAmountRow(
                        label: 'Amount due',
                        value: formatRs(_duePaisa / 100),
                        emphasized: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _amount,
                  enabled: !_locked,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Amount paid (Rs.)',
                  ),
                  validator: _validateAmount,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _locked
                        ? null
                        : () => setState(
                            () => _amount.text = numText(_duePaisa / 100),
                          ),
                    child: const Text('Pay the full amount due'),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Payment method', style: text.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in paymentMethods.entries)
                      PaymentMethodChip(
                        method: entry.key,
                        label: Text(entry.value),
                        selected: _method == entry.key,
                        onSelected: _locked
                            ? null
                            : (_) => setState(() => _method = entry.key),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _note,
                  enabled: !_locked,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                if (_awaitingConfirmation) ...[
                  const Text(
                    'Payment status unknown. Reconnect and retry the same payment.',
                  ),
                  TextButton(
                    onPressed: _saving ? null : _leaveUnconfirmed,
                    child: const Text('Leave to check history'),
                  ),
                ],
                TransactionAction(
                  onPressed: _saving ? null : _submit,
                  busy: _saving,
                  label: _awaitingConfirmation
                      ? 'Retry same payment'
                      : 'Record payment',
                  icon: Icons.payments_outlined,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
