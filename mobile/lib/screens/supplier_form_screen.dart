import 'package:flutter/material.dart';

import '../widgets/workspace_intro.dart';

import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/supplier_service.dart';
import '../widgets/error_banner.dart';

class SupplierFormScreen extends StatefulWidget {
  const SupplierFormScreen({
    super.key,
    this.supplier,
    this.returnSupplier = false,
  });

  final bool returnSupplier;
  final Supplier? supplier;

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = SupplierService();

  late final _name = TextEditingController(text: widget.supplier?.name ?? '');
  late final _phone = TextEditingController(text: widget.supplier?.phone ?? '');
  late final _address = TextEditingController(
    text: widget.supplier?.address ?? '',
  );

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.supplier != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      Supplier? created;

      if (_isEdit) {
        await _service.update(
          widget.supplier!.id,
          name: _name.text,
          phone: _phone.text,
          address: _address.text,
        );
      } else {
        created = await _service.create(
          name: _name.text,
          phone: _phone.text,
          address: _address.text,
        );
      }
      if (!mounted) return;
      if (widget.returnSupplier && !_isEdit) {
        Navigator.pop(context, created);
      } else {
        Navigator.pop(context, true);
      }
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
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit supplier' : 'Add supplier')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              WorkspaceIntro(
                icon: Icons.local_shipping_outlined,
                title: _isEdit ? 'Update supplier' : 'New supplier',
                subtitle: 'Keep supplier details together with purchase and payment records.',
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _name,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Supplier name',
                  prefixIcon: Icon(Icons.business_outlined),
                ),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'Enter a supplier name';
                  if (t.length > 100) return 'Supplier name is too long';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) => (v ?? '').trim().length > 20
                    ? 'Phone number is too long'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Address (optional)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (v) => (v ?? '').trim().length > 200
                    ? 'Address is too long'
                    : null,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? 'Save changes' : 'Add supplier'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
