import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _nprFormat = NumberFormat('#,##,###', 'en_IN');
  static final RegExp _thousands = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _monthDayFormat = DateFormat('dd MMM');

  static String npr(num amount) {
    return 'NPR ${_nprFormat.format(amount)}';
  }

  /// Full price value with thousands separators: 25000 -> 25,000.
  /// Used everywhere a price is displayed (no K/L abbreviation).
  static String amount(num value) {
    return value
        .toInt()
        .toString()
        .replaceAllMapped(_thousands, (m) => '${m[1]},');
  }

  static String date(DateTime date) {
    return _dateFormat.format(date);
  }

  // HH:mm — used in chat message timestamps
  static String time(DateTime date) {
    return _timeFormat.format(date);
  }

  static String timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _monthDayFormat.format(date);
  }
}
