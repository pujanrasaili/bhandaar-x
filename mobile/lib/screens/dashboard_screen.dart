import 'package:flutter/material.dart';

import '../models/day_total.dart';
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
import '../widgets/weekly_sales_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onGoodsIn,
    this.onGoodsOut,
    this.onProducts,
    this.onContacts,
  });

  final VoidCallback? onGoodsIn;
  final VoidCallback? onGoodsOut;
  final VoidCallback? onProducts;
  final VoidCallback? onContacts;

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
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    DataSignals.productsChanged.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    DataSignals.productsChanged.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;

    final requestId = ++_requestId;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<Object>([
        _summaryService.today(),
        _productService.list(lowStockOnly: true),
        _summaryService.trend().catchError((Object _) => <DayTotal>[]),
      ]);

      if (!mounted || requestId != _requestId) return;

      setState(() {
        _summary = results[0] as DailySummary;
        _lowStock = results[1] as List<Product>;
        _trend = results[2] as List<DayTotal>;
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

  @override
  Widget build(BuildContext context) {
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_summary == null) {
      return MessageView(
        icon: Icons.cloud_off_outlined,
        message: _error ?? 'Could not load the summary.',
        actionLabel: 'Try again',
        onAction: _load,
      );
    }

    final summary = _summary!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = DateTime.tryParse(summary.date);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          18,
          16,
          MediaQuery.paddingOf(context).bottom + 20,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Business overview',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date == null
                          ? summary.date
                          : MaterialLocalizations.of(context)
                                .formatMediumDate(date),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh dashboard',
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),

          const SizedBox(height: 18),

          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],

          if (_loading) const LinearProgressIndicator(minHeight: 2),

          _RevenueCard(summary: summary),

          const SizedBox(height: 24),

          Text('Quick actions', style: theme.textTheme.titleLarge),

          const SizedBox(height: 12),

          if (widget.onGoodsIn != null && widget.onGoodsOut != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.move_to_inbox_outlined,
                    title: 'Goods In',
                    subtitle: 'Receive stock',
                    onTap: widget.onGoodsIn!,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.point_of_sale_outlined,
                    title: 'Goods Out',
                    subtitle: 'New sale',
                    onTap: widget.onGoodsOut!,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          if (widget.onProducts != null && widget.onContacts != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'Products',
                    subtitle: 'Manage inventory',
                    onTap: widget.onProducts!,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.people_outline,
                    title: 'Contacts',
                    subtitle: 'Business partners',
                    onTap: widget.onContacts!,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 24),

          _SectionHeading(
            title: 'Stock alerts',
            action: widget.onProducts,
            actionLabel: 'View products',
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: summary.lowStockCount > 0
                        ? scheme.errorContainer
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    summary.lowStockCount > 0
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    color: summary.lowStockCount > 0
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.lowStockCount > 0
                            ? '${summary.lowStockCount} products need attention'
                            : 'Inventory looks good',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.lowStockCount > 0
                            ? 'Review items running low on stock.'
                            : 'No low-stock alerts at the moment.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          for (final product in _lowStock.take(5))
            _LowStockTile(product: product),

          if (summary.lowStockCount > 5)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                '${summary.lowStockCount - 5} more low-stock products',
                style: theme.textTheme.bodySmall,
              ),
            ),

          const SizedBox(height: 24),

          Text('Sales activity', style: theme.textTheme.titleLarge),

          const SizedBox(height: 12),

          if (_trend.isNotEmpty)
            WeeklySalesChart(days: _trend)
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Sales activity is not available right now.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),

          const SizedBox(height: 16),

          Text(
            'Estimated profit is calculated from sales after '
            'discounts minus the cost of goods sold.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.summary});

  final DailySummary summary;

  @override
  Widget build(BuildContext context) {
    final loss = summary.estimatedProfit < 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102C35), Color(0xFF123F43)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF315B60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  "Today's revenue",
                  style: TextStyle(
                    color: Color(0xFFC0DAD7),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Color(0xFF8DE5D5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            formatRs(summary.totalSales),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Color(0xFF426367)),
          const SizedBox(height: 10),
          _RevenueMetric(
            label: loss ? 'Estimated loss' : 'Estimated profit',
            value: formatRs(summary.estimatedProfit),
            color: loss ? const Color(0xFFFFB4AB) : const Color(0xFF8DE5D5),
            icon: loss
                ? Icons.trending_down_rounded
                : Icons.trending_up_rounded,
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _RevenueMetric(
                  label: 'Transactions',
                  value: '${summary.saleCount}',
                  icon: Icons.receipt_long_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _RevenueMetric(
                  label: 'Items sold',
                  value: '${summary.itemsSold}',
                  icon: Icons.shopping_bag_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RevenueMetric extends StatelessWidget {
  const _RevenueMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.color = Colors.white,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Color(0xFFC0DAD7), fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.actionLabel,
    this.action,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (action != null)
          TextButton(onPressed: action, child: Text(actionLabel)),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: scheme.onPrimaryContainer),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LowStockTile extends StatelessWidget {
  const _LowStockTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: scheme.surfaceContainerHighest,
          foregroundColor: scheme.onSurface,
          child: const Icon(Icons.inventory_2_outlined),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text('${product.stockQty} ${product.unit} remaining'),
        trailing: StatusBadge(
          label: product.stockQty == 0 ? 'Out of stock' : 'Low stock',
        ),
      ),
    );
  }
}
