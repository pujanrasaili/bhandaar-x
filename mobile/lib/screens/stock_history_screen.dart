import 'package:flutter/material.dart';

import '../models/product.dart';
import '../models/stock_movement.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../utils/format.dart';
import '../widgets/message_view.dart';

class StockHistoryScreen extends StatefulWidget {
  const StockHistoryScreen({super.key, required this.product});
  final Product product;

  @override
  State<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends State<StockHistoryScreen> {
  final _service = ProductService();
  List<StockMovement> _items = [];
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
      final items = await _service.movements(widget.product.id);
      if (!mounted) return;
      setState(() {
        _items = items;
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

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Scaffold(
      appBar: AppBar(title: Text('${p.name} · stock history')),
      body: _buildBody(p.unit),
    );
  }

  Widget _buildBody(String unit) {
    if (_loading && _items.isEmpty) {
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
    if (_items.isEmpty) {
      return const MessageView(
        icon: Icons.history,
        message: 'No stock changes recorded yet.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _MovementTile(movement: _items[i], unit: unit),
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement, required this.unit});
  final StockMovement movement;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final m = movement;
    // Direction is shown with an icon, a sign and words, never colour alone
    final (label, sign, icon) = switch (m.type) {
      'IN' => ('Stock in', '+', Icons.add_circle_outline),
      'OUT' => ('Stock out', '-', Icons.remove_circle_outline),
      _ => ('Adjustment', '', Icons.tune),
    };
    final details = [
      '${m.before} → ${m.after} $unit',
      if (m.note != null && m.note!.isNotEmpty) m.note!,
      if (m.by != null) 'by ${m.by}',
    ].join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: m.type == 'OUT'
              ? Theme.of(context).colorScheme.secondaryContainer
              : Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: m.type == 'OUT'
              ? Theme.of(context).colorScheme.onSecondaryContainer
              : Theme.of(context).colorScheme.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(
          '$label  $sign${m.quantity} $unit',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('$details\n${formatDateTime(m.createdAt)}'),
        isThreeLine: true,
      ),
    );
  }
}
