import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/navigation_aware_fab_location.dart';

import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/supplier_service.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';
import 'supplier_detail_screen.dart';
import 'supplier_form_screen.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final _service = SupplierService();
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<Supplier> _suppliers = [];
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
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.list(search: _searchController.text);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _suppliers = items;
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

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _openForm() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SupplierFormScreen()),
    );
    if (mounted && created == true) _load();
  }

  Future<void> _openDetail(Supplier s) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SupplierDetailScreen(supplier: s)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final totalDuePaisa = _suppliers.fold<int>(
      0,
      (sum, s) => sum + (s.balance * 100).round(),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButtonLocation: NavigationAwareFabLocation(
        MediaQuery.paddingOf(context).bottom,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: _openForm,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add supplier'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search supplier by name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _load();
                        },
                      ),
              ),
            ),
          ),
          if (!_loading && _error == null && _suppliers.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Payable to listed suppliers',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatRs(totalDuePaisa / 100),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: totalDuePaisa > 0
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _suppliers.isEmpty) {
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
      return MessageView(
        icon: Icons.local_shipping_outlined,
        message: _searchController.text.isNotEmpty
            ? 'No suppliers match your search.'
            : 'No suppliers yet.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          4,
          16,
          96 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: _suppliers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final s = _suppliers[i];
          final owes = s.balance > 0;
          return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: ListTile(
              onTap: () => _openDetail(s),
              title: Text(
                s.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                [
                  if (s.phone != null && s.phone!.isNotEmpty) s.phone!,
                  if (s.address != null && s.address!.isNotEmpty) s.address!,
                ].join(' · ').ifEmpty('No contact info'),
              ),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onPrimaryContainer,
                child: const Icon(Icons.local_shipping_outlined),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    owes ? 'Owe ${formatRs(s.balance)}' : 'Settled',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: owes
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
