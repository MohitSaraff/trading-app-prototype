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

/// `22 Dec 2026, 14:05:09`
String formatDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.day} ${_months[time.month - 1]} ${time.year}, '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}
