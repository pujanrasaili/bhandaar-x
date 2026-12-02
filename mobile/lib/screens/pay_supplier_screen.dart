import 'package:flutter/material.dart';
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
    if (paisa > _duePaisa) return 'More than the amount due (${formatRs(_duePaisa / 100)})';
    return null;
  }

  Future<void> _submit() async {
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
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pay supplier')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 16)],
              Text(widget.supplier.name, style: text.titleLarge),
              const SizedBox(height: 4),
              Text('Amount due: ${formatRs(_duePaisa / 100)}', style: text.titleMedium),
              const SizedBox(height: 20),
              TextFormField(
                controller: _amount,
                enabled: !_saving,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(labelText: 'Amount paid (Rs.)'),
                validator: _validateAmount,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _amount.text = numText(_duePaisa / 100)),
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
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: _method == entry.key,
                      onSelected: _saving ? null : (_) => setState(() => _method = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _note,
                enabled: !_saving,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Record payment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
