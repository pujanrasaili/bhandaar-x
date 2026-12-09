import 'package:flutter/material.dart';

import '../models/supplier.dart';
import '../services/api_exception.dart';
import '../services/purchase_service.dart';
import '../services/supplier_service.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';
import 'pay_supplier_screen.dart';
import 'record_purchase_screen.dart';
import 'supplier_form_screen.dart';

class SupplierDetailScreen extends StatefulWidget {
  const SupplierDetailScreen({super.key, required this.supplier});
  final Supplier supplier;

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  final _service = SupplierService();
  late Supplier _supplier = widget.supplier;
  List<LedgerEntry> _ledger = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _service.detail(widget.supplier.id);
      if (!mounted) return;
      setState(() {
        _supplier = detail.supplier;
        _ledger = detail.ledger;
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

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(supplier: _supplier),
      ),
    );
    if (mounted && changed == true) _load();
  }

  Future<void> _recordPurchase() async {
    final result = await Navigator.push<PurchaseResult>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordPurchaseScreen(supplier: _supplier),
      ),
    );
    if (!mounted) return;
    _load();
    if (result == null) return;
    _toast(
      result.duplicate
          ? 'This purchase was already recorded.'
          : 'Purchase recorded: ${formatRs(result.total)}',
    );
  }

  Future<void> _pay() async {
    final duplicate = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PaySupplierScreen(supplier: _supplier)),
    );
    if (!mounted) return;
    _load();
    if (duplicate == null) return;
    _toast(
      duplicate ? 'This payment was already recorded.' : 'Payment recorded.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_supplier.name),
        actions: [
          IconButton(
            tooltip: 'Edit supplier',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _edit,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _ledger.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _ledger.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error!,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }

    final s = _supplier;
    final owes = s.balancePaisa > 0;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_error != null)
          ListTile(
            leading: Icon(
              Icons.warning_amber_rounded,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(_error!),
            subtitle: const Text('The balance shown may be out of date.'),
            trailing: TextButton(onPressed: _load, child: const Text('Retry')),
          ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                owes ? 'You owe this supplier' : 'Nothing owed',
                style: text.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                formatRs(s.balance),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: owes
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              if (s.phone != null && s.phone!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Phone: ${s.phone}'),
              ],
              if (s.address != null && s.address!.isNotEmpty)
                Text('Address: ${s.address}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _loading || _error != null ? null : _recordPurchase,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Record purchase'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: owes && !_loading && _error == null
                    ? _pay
                    : null, // nothing to pay when settled
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Pay supplier'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('History', style: text.titleMedium),
        const SizedBox(height: 8),
        if (_ledger.isEmpty)
          const Text('No purchases or payments yet.')
        else
          for (final e in _ledger) _LedgerTile(entry: e),
      ],
    );
  }
}

class _LedgerTile extends StatelessWidget {
  const _LedgerTile({required this.entry});
  final LedgerEntry entry;
  @override
  Widget build(BuildContext context) {
    final e = entry;
    final String title;
    final String details;
    if (e.isPurchase) {
      final duePaisa =
          (e.amount * 100).round() - ((e.paidNow ?? 0) * 100).round();
      title = 'Purchase ${formatRs(e.amount)}';
      final paid = e.paidNow ?? 0;

      final method = paid > 0
          ? paymentMethods[e.method] ?? e.method ?? 'Unspecified'
          : 'Unpaid';

      details =
          'Paid now ${formatRs(paid)} · $method\n'
          'Due at purchase: ${formatRs(duePaisa / 100)}';
    } else {
      title = 'Payment ${formatRs(e.amount)}';
      final method = paymentMethods[e.method] ?? e.method ?? '';
      details = (e.note ?? '').isEmpty ? method : '$method · ${e.note}';
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: Icon(
          e.isPurchase ? Icons.inventory_2_outlined : Icons.payments_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('$details\n${formatDateTime(e.date)}'),
        isThreeLine: true,
      ),
    );
  }
}
