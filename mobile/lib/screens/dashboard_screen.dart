import '../models/day_total.dart';
import '../widgets/weekly_sales_chart.dart';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../models/summary.dart';
import '../services/api_exception.dart';
import '../services/data_signals.dart';
import '../services/product_service.dart';
import '../services/summary_service.dart';
import '../utils/format.dart';
import '../widgets/error_banner.dart';
import '../widgets/message_view.dart';
import '../widgets/status_badge.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onGoodsIn, this.onGoodsOut});

  final VoidCallback? onGoodsIn;
  final VoidCallback? onGoodsOut;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _summaryService = SummaryService();
  final _productService = ProductService();

  DailySummary? _summary;
  List<Product> _lowStock = [];
  List<DayTotal> _trend = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    DataSignals.productsChanged.addListener(_load); // refresh after a sale
    _load();
  }

  @override
  void dispose() {
    DataSignals.productsChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Both requests run at the same time
      final results = await Future.wait<Object>([
        _summaryService.today(),
        _productService.list(lowStockOnly: true),
        _summaryService.trend().catchError((Object _) => <DayTotal>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as DailySummary;
        _lowStock = results[1] as List<Product>;
        _trend = results[2] as List<DayTotal>;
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
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_summary == null) {
      return MessageView(
        icon: Icons.cloud_off,
        message: _error ?? 'Could not load the summary.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }

    final s = _summary!;
    final isLoss = s.estimatedProfit < 0;
    final text = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (widget.onGoodsIn != null && widget.onGoodsOut != null) ...[
            Text('Quick actions', style: text.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.move_to_inbox_outlined,
                    title: 'Goods In',
                    subtitle: 'Record purchase',
                    onTap: widget.onGoodsIn!,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.outbox_outlined,
                    title: 'Goods Out',
                    subtitle: 'Record sale',
                    onTap: widget.onGoodsOut!,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          Text('Today \u00B7 ${s.date}', style: text.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.payments_outlined,
                  label: 'Sales',
                  value: formatRs(s.totalSales),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: isLoss ? Icons.trending_down : Icons.trending_up,
                  label: isLoss ? 'Estimated loss' : 'Estimated profit',
                  value: formatRs(s.estimatedProfit),
                  warn: isLoss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.receipt_long_outlined,
                  label: 'Sales made',
                  value: '${s.saleCount}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Items sold',
                  value: '${s.itemsSold}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Estimated profit = sales after discounts minus cost of goods sold.',
            style: text.bodySmall,
          ),
          if (_trend.isNotEmpty) ...[
            const SizedBox(height: 16),
            WeeklySalesChart(days: _trend),
          ],
          const SizedBox(height: 24),
          Text('Low stock (${s.lowStockCount})', style: text.titleMedium),
          const SizedBox(height: 8),
          if (_lowStock.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('All products are well stocked.'),
            )
          else ...[
            for (final p in _lowStock.take(5)) _LowStockTile(product: p),
            if (_lowStock.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+ ${_lowStock.length - 5} more in the Products tab',
                  style: text.bodySmall,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.warn = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final color = warn
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          // Shrinks long amounts instead of overflowing on small phones
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _LowStockTile extends StatelessWidget {
  const _LowStockTile({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        title: Text(
          p.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${p.stockQty} ${p.unit} left \u00B7 alert at ${p.lowStockAlert}',
        ),
        trailing: StatusBadge(
          label: p.stockQty == 0 ? 'Out of stock' : 'Low stock',
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer, size: 26),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Icon(Icons.arrow_forward, size: 18, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
