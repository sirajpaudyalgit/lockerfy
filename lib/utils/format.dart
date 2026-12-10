const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _hm(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')}';
}

String _mer(DateTime d) => d.hour >= 12 ? 'PM' : 'AM';

String fmtTime(DateTime d) => '${_hm(d)} ${_mer(d)}';

/// "2:00 – 6:00 PM" (or "11:00 AM – 1:00 PM" when the meridiem differs).
String fmtRangeCompact(DateTime s, DateTime e) =>
    _mer(s) == _mer(e) ? '${_hm(s)} – ${fmtTime(e)}' : '${fmtTime(s)} – ${fmtTime(e)}';

String fmtRangeFull(DateTime s, DateTime e) => '${fmtTime(s)} – ${fmtTime(e)}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dayLabel(DateTime d, {bool lower = false}) {
  final diff = dateOnly(d).difference(dateOnly(DateTime.now())).inDays;
  String s;
  if (diff == 0) {
    s = 'Today';
  } else if (diff == 1) {
    s = 'Tomorrow';
  } else if (diff == -1) {
    s = 'Yesterday';
  } else {
    return '${_months[d.month - 1]} ${d.day}';
  }
  return lower ? s.toLowerCase() : s;
}

String fmtDuration(int hours) => hours == 1 ? '1 hour' : '$hours hours';

String fmtCountdown(Duration d) {
  if (d.isNegative) return '00:00:00';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

String fmtStamp(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year} · ${fmtTime(d)}';

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// "Aayush Sharma" -> "Aayush S."
String shortName(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'Guest';
  if (parts.length == 1) return parts.first;
  return '${parts.first} ${parts.last[0].toUpperCase()}.';
}