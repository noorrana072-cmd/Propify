import 'package:intl/intl.dart';

class AppTimeUtils {
  /// Parse raw date string from server into a correct local [DateTime].
  /// Handles UTC strings missing 'Z' suffix so timezones are accurate.
  static DateTime parseServerDateTime(dynamic raw) {
    if (raw == null) return DateTime.now();
    if (raw is DateTime) return raw.toLocal();

    String str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return DateTime.now();

    try {
      // If it doesn't specify timezone (no 'Z' or '+' or '-' offset), assume it's already local time (as per server config)
      if (!str.endsWith('Z') && !str.endsWith('z')) {
        final hasOffset = RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
        if (!hasOffset) {
          str = str.replaceAll(' ', 'T');
          return DateTime.parse(str);
        }
      }
      return DateTime.parse(str).toLocal();
    } catch (_) {
      try {
        return DateTime.parse(raw.toString()).toLocal();
      } catch (_) {
        return DateTime.now();
      }
    }
  }

  /// Format as relative "time ago" string (e.g., "Just now", "5m ago", "2h ago", "Yesterday")
  static String formatTimeAgo(dynamic raw, {bool short = false}) {
    if (raw == null) return '';
    final dt = parseServerDateTime(raw);
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      final mins = diff.inMinutes;
      return short ? '${mins}m ago' : '$mins min ago';
    } else if (diff.inHours < 24 && now.day == dt.day) {
      final hours = diff.inHours;
      return short ? '${hours}h ago' : '$hours ${hours == 1 ? "hour" : "hours"} ago';
    } else if (diff.inDays <= 1 || (now.day - dt.day == 1 && now.month == dt.month)) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return short ? '${diff.inDays}d ago' : '${diff.inDays} days ago';
    } else {
      return DateFormat('dd/MM/yyyy').format(dt);
    }
  }

  /// Format as clock time (e.g. "10:25 AM")
  static String formatClockTime(dynamic raw) {
    if (raw == null) return '';
    final dt = parseServerDateTime(raw);
    return DateFormat('h:mm a').format(dt);
  }

  /// Format for chat list or notification item: "10:25 AM" if today, "Yesterday", or "dd/MM/yy"
  static String formatChatDateOrTime(dynamic raw) {
    if (raw == null) return '';
    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return '';

    final dt = parseServerDateTime(raw);
    final now = DateTime.now();

    final isToday = now.year == dt.year && now.month == dt.month && now.day == dt.day;
    final isYesterday = now.year == dt.year && now.month == dt.month && (now.day - dt.day == 1);

    if (isToday) {
      return DateFormat('h:mm a').format(dt);
    } else if (isYesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('dd/MM/yy').format(dt);
    }
  }
}
