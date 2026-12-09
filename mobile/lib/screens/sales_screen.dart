import 'package:flutter/material.dart';

import '../models/sale.dart';
import '../models/supplier.dart' show paymentMethods;
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/sale_service.dart';
import '../services/session.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _service = SaleService();

  List<Sale> _sales = [];
  bool _loading = true;
  bool _todayOnly = true;
  String? _error;
  int _requestId = 0; // ignore slow, out-of-date responses

  @override
  void initState() {
    super.initState();
    DataSignals.productsChanged.addListener(_load); // fires after every sale
    _load();
  }

  @override
  void dispose() {
    DataSignals.productsChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final today = _todayOnly ? nepalToday() : null;
      final items = await _service.list(from: today, to: today);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _sales = items;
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

  void _setFilter(bool todayOnly) {
    if (_todayOnly == todayOnly) return;
    setState(() => _todayOnly = todayOnly);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    // Sum in paisa (whole numbers) to avoid floating-point drift
    final totalPaisa = _sales.fold<int>(
      0,
      (sum, s) => sum + (s.totalAmount * 100).round(),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Today'),
                selected: _todayOnly,
                onSelected: (_) => _setFilter(true),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('All'),
                selected: !_todayOnly,
                onSelected: (_) => _setFilter(false),
              ),
              const Spacer(),
            ],
          ),
        ),
        if (!_loading && _error == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  formatRs(totalPaisa / 100),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text('${_sales.length} sales shown'),
                leading: const Icon(Icons.receipt_long_outlined),
              ),
            ),
          ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading && _sales.isEmpty) {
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
    if (_sales.isEmpty) {
      return MessageView(
        icon: Icons.receipt_long_outlined,
        message: _todayOnly ? 'No sales recorded today.' : 'No sales yet.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
        itemCount: _sales.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _SaleCard(sale: _sales[i]),
      ),
    );
  }
}

class _SaleCard extends StatelessWidget {
  const _SaleCard({required this.sale});
  final Sale sale;

  @override
  Widget build(BuildContext context) {
    final s = sale;
    final who = (Session.isAdmin && s.soldBy != null) ? ' · ${s.soldBy}' : '';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ExpansionTile(
        shape: const Border(), // removes the default divider lines
        collapsedShape: const Border(),
        title: Text(
          formatRs(s.totalAmount),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${s.customer ?? 'Walk-in customer'}\n${formatDateTime(s.createdAt)}$who',
        ),

        children: [
          ListTile(
            dense: true,
            title: const Text('Payment method'),
            trailing: Text(
              paymentMethods[s.paymentMethod] ??
                  (s.totalAmount == 0 ? 'No payment required' : 'Unspecified'),
            ),
          ),
          if (s.discountAmount > 0) ...[
            ListTile(
              dense: true,
              title: const Text('Subtotal'),
              trailing: Text(formatRs(s.subtotalAmount)),
            ),
            ListTile(
              dense: true,
              title: Text(
                s.discountPercent == null
                    ? 'Discount'
                    : 'Discount (${s.discountPercent!.toStringAsFixed(2)}%)',
              ),
              trailing: Text('- ${formatRs(s.discountAmount)}'),
            ),
            const Divider(),
          ],
          for (final l in s.items)
            ListTile(
              dense: true,
              title: Text('${l.quantity} × ${l.name}'),
              subtitle: Text('${formatRs(l.unitPrice)} each'),
              trailing: Text(formatRs(l.lineTotal)),
            ),
        ],
      ),
    );
  }
}
