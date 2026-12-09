import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/navigation_aware_fab_location.dart';

import '../models/customer.dart';
import '../models/supplier.dart' show paymentMethods;
import '../services/api_exception.dart';
import '../services/customer_service.dart';
import '../services/session.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({
    super.key,
    this.selectionMode = false,
    this.embedded = false,
  });

  final bool embedded;

  final bool selectionMode;

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _service = CustomerService();
  final _search = TextEditingController();

  Timer? _debounce;

  List<Customer> _customers = [];
  bool _loading = true;
  String? _error;

  int _page = 1;
  int _total = 0;
  int _requestId = 0;
  bool _hasMore = false;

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

  Future<void> _load({int page = 1}) async {
    final requestId = ++_requestId;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _service.list(search: _search.text, page: page);

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _customers = result.items;
        _page = result.page;
        _total = result.total;
        _hasMore = result.hasMore;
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

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _requestId++;

    setState(() {
      _loading = true;
    });

    _debounce = Timer(const Duration(milliseconds: 400), () => _load());
  }

  Future<void> _addCustomer() async {
    final customer = await Navigator.push<Customer>(
      context,
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );

    if (!mounted || customer == null) return;

    if (widget.selectionMode) {
      Navigator.pop(context, customer);
      return;
    }

    _search.clear();
    _load();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Customer added successfully.')),
    );
  }

  Future<void> _openCustomer(Customer customer) async {
    if (widget.selectionMode) {
      Navigator.pop(context, customer);
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerDetailScreen(customer: customer),
      ),
    );

    if (mounted) _load(page: _page);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(
                widget.selectionMode ? 'Select customer' : 'Customers',
              ),
              actions: [
                IconButton(
                  tooltip: 'Refresh customers',
                  onPressed: _loading ? null : () => _load(),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      floatingActionButtonLocation: NavigationAwareFabLocation(
        widget.embedded ? MediaQuery.paddingOf(context).bottom : 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _addCustomer,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add customer'),
      ),
      body: SafeArea(
        bottom: !widget.embedded,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _search,
                maxLength: 100,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search name or phone',
                  counterText: '',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _debounce?.cancel();
                            _search.clear();
                            _load();
                          },
                        ),
                ),
              ),
            ),
            if (!_loading && _error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Text(
                      '$_total customers',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const Spacer(),
                    if (_total > 0)
                      Text('Page $_page', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            Expanded(child: _buildBody()),
            if (!_loading && _error == null && (_page > 1 || _hasMore))
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  88 +
                      (widget.embedded
                          ? MediaQuery.paddingOf(context).bottom
                          : 0),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed: _page > 1
                          ? () => _load(page: _page - 1)
                          : null,
                      child: const Text('Previous'),
                    ),
                    OutlinedButton(
                      onPressed: _hasMore ? () => _load(page: _page + 1) : null,
                      child: const Text('Next'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: () => _load(page: _page),
      );
    }

    if (_customers.isEmpty) {
      return MessageView(
        icon: Icons.people_outline,
        message: _search.text.trim().isNotEmpty
            ? 'No customers match your search.'
            : 'No customers yet. Add your first customer.',
      );
    }

    final scheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () => _load(page: _page),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          _page > 1 || _hasMore
              ? 8
              : 96 +
                    (widget.embedded
                        ? MediaQuery.paddingOf(context).bottom
                        : 0),
        ),
        itemCount: _customers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final customer = _customers[index];

          final contacts = [
            if ((customer.phone ?? '').isNotEmpty) customer.phone!,
            if ((customer.address ?? '').isNotEmpty) customer.address!,
          ].join(' | ');

          return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: const Icon(Icons.person_outline),
              ),
              title: Text(
                customer.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                contacts.isEmpty ? 'No contact information' : contacts,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openCustomer(customer),
            ),
          );
        },
      ),
    );
  }
}

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key, this.customer});

  final Customer? customer;

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = CustomerService();

  late final _name = TextEditingController(text: widget.customer?.name ?? '');

  late final _phone = TextEditingController(text: widget.customer?.phone ?? '');

  late final _address = TextEditingController(
    text: widget.customer?.address ?? '',
  );

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.customer != null;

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
      final Customer customer;

      if (_isEdit) {
        customer = await _service.update(
          widget.customer!.id,
          name: _name.text,
          phone: _phone.text,
          address: _address.text,
        );
      } else {
        customer = await _service.create(
          name: _name.text,
          phone: _phone.text,
          address: Session.isAdmin ? _address.text : null,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, customer);
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit customer' : 'Add customer')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Customer information',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Only the customer name is required.'),
              const SizedBox(height: 24),
              TextFormField(
                controller: _name,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Customer name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';

                  if (text.isEmpty) {
                    return 'Enter a customer name';
                  }

                  if (text.length > 100) {
                    return 'Maximum 100 characters';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phone number (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) => (value ?? '').trim().length > 20
                    ? 'Maximum 20 characters'
                    : null,
              ),
              if (Session.isAdmin) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _address,
                  enabled: !_saving,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Address (optional)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) => (value ?? '').trim().length > 200
                      ? 'Maximum 200 characters'
                      : null,
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(_isEdit ? 'Save changes' : 'Add customer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({super.key, required this.customer});

  final Customer customer;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  final _service = CustomerService();

  late Customer _customer = widget.customer;

  List<CustomerSale> _sales = [];

  bool _loading = true;
  String? _error;

  int _page = 1;
  int _total = 0;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final customer = await _service.getOne(_customer.id);

      final history = Session.isAdmin
          ? await _service.getSales(customer.id, page: page)
          : null;

      if (!mounted) return;

      setState(() {
        _customer = customer;
        _sales = history?.items ?? [];
        _page = history?.page ?? 1;
        _total = history?.total ?? 0;
        _hasMore = history?.hasMore ?? false;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<Customer>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(customer: _customer),
      ),
    );

    if (!mounted || updated == null) return;

    setState(() => _customer = updated);

    await _load(page: _page);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer details'),
        actions: [
          if (Session.isAdmin)
            IconButton(
              tooltip: 'Edit customer',
              onPressed: _loading ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: () => _load(page: _page),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: () => _load(page: _page),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(Icons.person_outline, size: 30),
                ),
                const SizedBox(height: 16),
                Text(_customer.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text('Phone: ${_customer.phone ?? "Not provided"}'),
                if (Session.isAdmin) ...[
                  const SizedBox(height: 8),
                  Text('Address: ${_customer.address ?? "Not provided"}'),
                ],
              ],
            ),
          ),
          if (Session.isAdmin) ...[
            const SizedBox(height: 24),
            Text('Sales history', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '$_total recorded transactions',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (_sales.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No linked sales yet.')),
              ),
            for (final sale in _sales)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                color: scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: ListTile(
                  leading: Icon(
                    Icons.receipt_long_outlined,
                    color: scheme.primary,
                  ),
                  title: Text(
                    formatRs(sale.totalAmount),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      formatDateTime(sale.createdAt.toLocal()),
                      'Payment: ${paymentMethods[sale.paymentMethod] ?? (sale.totalAmount == 0 ? "No payment required" : "Unspecified")}',
                      if (sale.discountRateBps != null)
                        'Discount rate: ${numText(sale.discountRateBps! / 100)}%',
                      if (sale.discountAmount > 0)
                        'Discount: ${formatRs(sale.discountAmount)}',
                    ].join('\n'),
                  ),
                ),
              ),
            if (_page > 1 || _hasMore)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: _page > 1 ? () => _load(page: _page - 1) : null,
                    child: const Text('Previous'),
                  ),
                  Text('Page $_page'),
                  OutlinedButton(
                    onPressed: _hasMore ? () => _load(page: _page + 1) : null,
                    child: const Text('Next'),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
