/// Formats an amount as rupees, e.g. Rs. 1,250 or Rs. 99.50
String formatRs(num value) {
  final isWhole = value == value.roundToDouble();
  final parts = value.toStringAsFixed(isWhole ? 0 : 2).split('.');
  final grouped = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return 'Rs. ${parts.length > 1 ? '$grouped.${parts[1]}' : grouped}';
}
