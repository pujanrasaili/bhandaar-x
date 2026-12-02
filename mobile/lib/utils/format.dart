/// Formats an amount as rupees, e.g. Rs. 1,250 or Rs. 99.50
String formatRs(num value) {
  final isWhole = value == value.roundToDouble();
  final parts = value.toStringAsFixed(isWhole ? 0 : 2).split('.');
  final grouped = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return 'Rs. ${parts.length > 1 ? '$grouped.${parts[1]}' : grouped}';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// e.g. "02 Dec 2026, 1:56 PM" in the phone's local time
String formatDateTime(DateTime d) {
  final hour12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final suffix = d.hour >= 12 ? 'PM' : 'AM';
  return '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}, $hour12:$minute $suffix';
}

/// Today's date in Nepal (UTC+05:45) as YYYY-MM-DD, the format the API expects
String nepalToday() {
  final n = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 45));
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}
