/// Nepali digit grouping: 1,250 / 12,345 / 1,00,000 / 12,34,567
String _groupNepali(String digits) {
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

/// Formats an amount as rupees, e.g. Rs. 1,250, Rs. 12,34,567 or Rs. 99.50
String formatRs(num value) {
  final negative = value < 0;
  final abs = value.abs();
  final isWhole = abs == abs.roundToDouble();
  final parts = abs.toStringAsFixed(isWhole ? 0 : 2).split('.');
  final grouped = _groupNepali(parts[0]);
  final amount = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  return 'Rs. ${negative ? '-' : ''}$amount';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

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

/// Shows 180 instead of 180.0 in text fields
String numText(num? v) {
  if (v == null) return '';
  return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

/// Parses a valid rupee string (up to 2 decimals) into integer paisa, or null
int? parsePaisa(String raw) {
  final t = raw.trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(t)) return null;
  final parts = t.split('.');
  final rupees = int.tryParse(parts[0]);
  if (rupees == null) return null;
  final frac = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
  return rupees * 100 + int.parse(frac);
}

/// Parses a non-negative integer string, or returns null
int? parseWhole(String raw) {
  final t = raw.trim();
  if (!RegExp(r'^\d+$').hasMatch(t)) return null;
  return int.tryParse(t);
}
