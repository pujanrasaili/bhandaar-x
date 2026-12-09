import 'dart:async';

import 'package:flutter/material.dart';

import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/supplier_service.dart';
import '../widgets/message_view.dart';
import 'supplier_form_screen.dart';

class SupplierPickerScreen extends StatefulWidget {
  const SupplierPickerScreen({super.key, this.selectedId});

  final String? selectedId;

  @override
  State<SupplierPickerScreen> createState() => _SupplierPickerScreenState();
}

class _SupplierPickerScreenState extends State<SupplierPickerScreen> {
  final _service = SupplierService();
  final _search = TextEditingController();

  List<Supplier> _suppliers = [];

  Timer? _debounce;
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final suppliers = await _service.list(search: _search.text);

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _suppliers = suppliers;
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

  void _searchChanged(String value) {
    _debounce?.cancel();
    _requestId++;

    setState(() {
      _loading = true;
    });

    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _addSupplier() async {
    final supplier = await Navigator.push<Supplier>(
      context,
      MaterialPageRoute(
        builder: (_) => const SupplierFormScreen(returnSupplier: true),
      ),
    );

    if (!mounted || supplier == null) return;

    Navigator.pop(context, supplier);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Select supplier')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _search,
                maxLength: 100,
                onChanged: _searchChanged,
                decoration: InputDecoration(
                  hintText: 'Search supplier name',
                  counterText: '',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _debounce?.cancel();
                            _search.clear();
                            _load();
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
            Expanded(child: _buildList(scheme)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _addSupplier,
                  icon: const Icon(Icons.add),
                  label: const Text('Add new supplier'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ColorScheme scheme) {
    if (_loading) {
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

    if (_suppliers.isEmpty) {
      return const MessageView(
        icon: Icons.local_shipping_outlined,
        message: 'No matching suppliers. Add a new supplier below.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _suppliers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final supplier = _suppliers[index];

          return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.local_shipping_outlined),
              ),
              title: Text(supplier.name),
              subtitle: Text(supplier.phone ?? 'No phone number'),
              trailing: Icon(
                supplier.id == widget.selectedId
                    ? Icons.check_circle
                    : Icons.chevron_right,
              ),
              onTap: () => Navigator.pop(context, supplier),
            ),
          );
        },
      ),
    );
  }
}
