import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../models/supplier.dart';
import '../services/supplier_service.dart';
import 'supplier_form_screen.dart';
import 'supplier_picker_screen.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';
import 'stock_history_screen.dart';

String _numText(num? v) {
  if (v == null) return '';
  return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

String? _requiredText(String? v, String label, {int max = 100}) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Enter $label';
  if (t.length > max) return '$label is too long';
  return null;
}

String? _amount(String? v, String label) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Enter $label';
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(t)) {
    return 'Use numbers only, up to 2 decimals';
  }
  return null;
}

String? _wholeNumber(String? v, String label) {
  if (v == null || v.trim().isEmpty) return 'Enter $label';
  final n = int.tryParse(v.trim());
  if (n == null || n < 0) return 'Enter a whole number';
  return null;
}

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, this.purchaseSupplierId});

  final String? purchaseSupplierId;

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = ProductService();
  final _picker = ImagePicker();
  final _supplierService = SupplierService();

  late String? _supplierId =
      widget.purchaseSupplierId ?? widget.product?.preferredSupplierId;

  Future<String>? _supplierName;

  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _unit = TextEditingController(text: widget.product?.unit ?? 'pcs');
  late final _cost = TextEditingController(
    text: _numText(widget.product?.costPrice),
  );
  late final _price = TextEditingController(
    text: _numText(widget.product?.sellingPrice),
  );
  late final _low = TextEditingController(
    text: (widget.product?.lowStockAlert ?? 5).toString(),
  );
  final _opening = TextEditingController(text: '0');

  XFile? _pickedImage;
  late String? _imageUrl = widget.product?.imageUrl;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.product != null;

  bool get _fromPurchase => widget.purchaseSupplierId != null;

  @override
  void initState() {
    super.initState();

    if (_supplierId != null) {
      _supplierName = _supplierService
          .detail(_supplierId!)
          .then((detail) => detail.supplier.name);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _sku, _unit, _cost, _price, _low, _opening]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() {
          _pickedImage = picked;
          _error = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(
        () =>
            _error = 'Could not access photo. Check camera/storage permission.',
      );
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_pickedImage != null || _imageUrl != null)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  'Remove photo',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _pickedImage = null;
                    _imageUrl = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  void _applySupplier(Supplier supplier) {
    setState(() {
      _supplierId = supplier.id;
      _supplierName = Future.value(supplier.name);
    });
  }

  Future<void> _selectSupplier() async {
    FocusScope.of(context).unfocus();

    final supplier = await Navigator.push<Supplier>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierPickerScreen(selectedId: _supplierId),
      ),
    );

    if (!mounted || supplier == null) return;

    _applySupplier(supplier);
  }

  Future<void> _addSupplier() async {
    FocusScope.of(context).unfocus();

    final supplier = await Navigator.push<Supplier>(
      context,
      MaterialPageRoute(
        builder: (_) => const SupplierFormScreen(returnSupplier: true),
      ),
    );

    if (!mounted || supplier == null) return;

    _applySupplier(supplier);
  }

  Widget _supplierField() {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Supplier information',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: ListTile(
            leading: const Icon(Icons.local_shipping_outlined),
            title: const Text('Preferred supplier (optional)'),
            subtitle: _supplierId == null
                ? const Text('Select existing supplier')
                : FutureBuilder<String>(
                    future: _supplierName,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text('Saved supplier - name unavailable');
                      }

                      return Text(snapshot.data ?? 'Loading supplier...');
                    },
                  ),
            onTap: _saving ? null : _selectSupplier,
            trailing: _supplierId == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: 'Remove supplier',
                    onPressed: _saving
                        ? null
                        : () {
                            setState(() {
                              _supplierId = null;
                              _supplierName = null;
                            });
                          },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _addSupplier,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Add new supplier'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Optional. Actual suppliers are recorded in purchase history.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final cost = double.parse(_cost.text.trim());
    final price = double.parse(_price.text.trim());
    if (price < cost) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Selling below cost?'),
          content: Text(
            'The selling price (${formatRs(price)}) is lower than the cost price '
            '(${formatRs(cost)}). Every sale will show a loss. Save anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save anyway'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      String? finalImageUrl = _imageUrl;
      if (_pickedImage != null) {
        finalImageUrl = await _service.uploadImage(_pickedImage!);
      }

      final data = <String, dynamic>{
        'name': _name.text.trim(),
        'sku': _sku.text.trim(),
        'unit': _unit.text.trim(),
        'imageUrl': finalImageUrl,
        'preferredSupplierId': _supplierId,
        'costPrice': cost,
        'sellingPrice': price,
        'lowStockAlert': int.parse(_low.text.trim()),
        if (!_isEdit)
          'openingStock': _fromPurchase ? 0 : int.parse(_opening.text.trim()),
      };

      if (_isEdit) {
        await _service.update(widget.product!.id, data);
      } else {
        final created = await _service.create(data);

        if (_fromPurchase) {
          if (!mounted) return;
          Navigator.pop(context, created);
          return;
        }
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not upload photo. Check your internet connection.';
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Archive'),
          ),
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
    List<TextInputFormatter>? inputFormatters,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_saving,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        decoration: InputDecoration(labelText: label, helperText: helper),
      ),
    );
  }

  Widget _photoCard() {
    Widget preview;
    if (_pickedImage != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(_pickedImage!.path),
          width: 64,
          height: 64,
          fit: BoxFit.cover,
        ),
      );
    } else if (_imageUrl != null && _imageUrl!.isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          _imageUrl!,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholderBox(),
        ),
      );
    } else {
      preview = _placeholderBox();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            preview,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Product photo (optional)',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Choose a product image',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _saving ? null : _showPhotoOptions,
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: Text(
                (_pickedImage != null || _imageUrl != null) ? 'Change' : 'Add',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderBox() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.inventory_2_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    const whole = TextInputType.number;
    final moneyFmt = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    final intFmt = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit product' : 'Add product')),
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
              _photoCard(),
              Text(
                'Product details',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _name,
                label: 'Product name',
                validator: (v) => _requiredText(v, 'a product name'),
              ),
              _field(
                controller: _sku,
                label: 'SKU / code (optional)',
                helper: 'Must be unique in your shop',
                validator: (v) =>
                    (v ?? '').trim().length > 50 ? 'SKU is too long' : null,
              ),
              _field(
                controller: _unit,
                label: 'Unit (pcs, kg, box...)',
                validator: (v) => _requiredText(v, 'a unit', max: 20),
              ),
              Text('Pricing', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _field(
                controller: _cost,
                label: 'Cost price (Rs.)',
                keyboardType: decimal,
                inputFormatters: moneyFmt,
                validator: (v) => _amount(v, 'the cost price'),
              ),
              _field(
                controller: _price,
                label: 'Selling price (Rs.)',
                keyboardType: decimal,
                inputFormatters: moneyFmt,
                validator: (v) => _amount(v, 'the selling price'),
              ),
              _supplierField(),
              Text(
                'Stock settings',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _low,
                label: 'Low-stock alert at',
                keyboardType: whole,
                inputFormatters: intFmt,
                helper: 'You will see a warning at or below this quantity',
                validator: (v) => _wholeNumber(v, 'a quantity'),
              ),
              if (_isEdit)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current stock: ${widget.product!.stockQty} ${widget.product!.unit}. '
                        'Stock changes through sales and purchases.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StockHistoryScreen(product: widget.product!),
                          ),
                        ),
                        icon: const Icon(Icons.history),
                        label: const Text('View stock history'),
                      ),
                    ],
                  ),
                )
              else if (!_fromPurchase)
                _field(
                  controller: _opening,
                  label: 'Opening stock',
                  keyboardType: whole,
                  inputFormatters: intFmt,
                  validator: (v) => _wholeNumber(v, 'the opening stock'),
                ),
              if (_fromPurchase)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Opening stock starts at zero. Stock will be added '
                    'when you confirm the purchase.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 8),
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
                    : Text(_isEdit ? 'Save changes' : 'Add product'),
              ),
              if (_isEdit) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _saving ? null : _archive,
                  icon: Icon(
                    Icons.archive_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  label: Text(
                    'Archive product',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
