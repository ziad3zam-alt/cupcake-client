/// Dates the API sends as ISO strings, shown as something a person can read.
///
/// One helper on purpose: every place in the app that shows a date calls this,
/// so the Arabic pass can change the wording here once instead of hunting for
/// formatted dates in every screen. No `intl` dependency - the month names are
/// the three-letter English ones for now.
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// `2026-12-27T13:27:38.026Z` becomes `27 Dec 2026`, or `27 Dec 2026, 1:27 PM`
/// when the time of day matters. Anything unparseable is passed through as-is.
String readableDate(dynamic value, {bool withTime = false}) {
  if (value == null) return '';
  final text = value.toString();
  if (text.isEmpty) return '';
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return text;
  final local = parsed.toLocal();
  final date = '${local.day} ${_months[local.month - 1]} ${local.year}';
  if (!withTime) return date;
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$date, $hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}
