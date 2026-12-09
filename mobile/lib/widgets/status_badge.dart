import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final outOfStock = label == 'Out of stock';

    final foreground = outOfStock
        ? (dark ? const Color(0xFFFFB4AB) : const Color(0xFFB91C1C))
        : (dark ? const Color(0xFFFFCC80) : const Color(0xFF92400E));

    final background = outOfStock
        ? (dark ? const Color(0xFF472323) : const Color(0xFFFEE2E2))
        : (dark ? const Color(0xFF392A17) : const Color(0xFFFFF4DD));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            outOfStock ? Icons.error_outline : Icons.warning_amber_rounded,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
