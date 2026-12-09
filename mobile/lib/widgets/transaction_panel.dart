import 'package:flutter/material.dart';

// Shared visual treatment for checkout and purchase summaries.
class TransactionPanel extends StatelessWidget {
  const TransactionPanel({super.key, required this.child, this.inset = true});

  final Widget child;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    return Container(
      width: double.infinity,
      margin: inset
          ? const EdgeInsets.fromLTRB(12, 6, 12, 12)
          : EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        gradient: highContrast
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.surface,
                  Color.alphaBlend(
                    scheme.primary.withValues(alpha: 0.045),
                    scheme.surface,
                  ),
                ],
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: highContrast ? scheme.outline : scheme.outlineVariant,
        ),
        boxShadow: highContrast
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: child,
    );
  }
}

class TransactionAmountRow extends StatelessWidget {
  const TransactionAmountRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.amountColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? amountColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final amount = Text(
      value,
      key: ValueKey(value),
      textAlign: TextAlign.end,
      style:
          (emphasized
                  ? theme.textTheme.headlineSmall
                  : theme.textTheme.bodyMedium)
              ?.copyWith(
                color:
                    amountColor ??
                    (emphasized ? scheme.primary : scheme.onSurface),
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
    );
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: emphasized ? 10 : 4,
        horizontal: emphasized ? 10 : 0,
      ),
      decoration: emphasized
          ? BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
                color: emphasized ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.centerRight,
                children: [
                  ...previous.map((child) => ExcludeSemantics(child: child)),
                  ?current,
                ],
              ),
              child: amount,
            ),
          ),
        ],
      ),
    );
  }
}

class TransactionAction extends StatelessWidget {
  const TransactionAction({
    super.key,
    required this.onPressed,
    required this.label,
    this.busy = false,
    this.icon = Icons.check_circle_outline,
  });

  final VoidCallback? onPressed;
  final String label;
  final bool busy;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(icon, size: 21),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                busy ? 'Processing...' : label,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentMethodChip extends StatelessWidget {
  const PaymentMethodChip({
    super.key,
    required this.method,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String method;
  final Widget label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final icon = switch (method) {
      'CASH' => Icons.payments_outlined,
      'BANK_TRANSFER' => Icons.account_balance_outlined,
      'ESEWA' || 'KHALTI' => Icons.phone_android_outlined,
      _ => Icons.more_horiz,
    };
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 17,
        color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
      label: label,
      selected: selected,
      showCheckmark: true,
      onSelected: onSelected,
    );
  }
}
