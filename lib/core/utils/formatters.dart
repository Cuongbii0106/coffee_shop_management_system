/// Central formatting helpers for Customer-facing displays.
/// Keeps format consistent across all screens.
class Formatters {
  Formatters._();

  /// Format VND integer as "75,000 VND".
  static String currency(int amount) {
    if (amount == 0) return '0 VND';
    final abs = amount.abs();
    final str = abs.toString();
    // Insert commas every 3 digits from right
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write(',');
      buffer.write(str[i]);
    }
    final sign = amount < 0 ? '-' : '';
    return '$sign$buffer VND';
  }

  /// Format VND as compact "75k" for cards/summaries.
  static String currencyCompact(int amount) {
    if (amount == 0) return '0k';
    final k = amount ~/ 1000;
    return '${k}k';
  }

  /// Format ISO-8601 date string to display format.
  /// Input: "2026-07-18T10:30:00.000Z"
  /// Output: "Jul 18, 2026 - 10:30 AM"
  static String dateTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final months = [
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
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final am = dt.hour >= 12 ? 'PM' : 'AM';
      final min = dt.minute.toString().padLeft(2, '0');
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year} - $h:$min $am';
    } catch (_) {
      return iso;
    }
  }

  /// Format order status for display.
  static String orderStatus(String status) {
    switch (status) {
      case 'pending_confirmation':
        return 'Pending Confirmation';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'delivering':
        return 'Delivering';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  /// Format payment status for display.
  static String paymentStatus(String status) {
    switch (status) {
      case 'unpaid':
        return 'Unpaid';
      case 'pending':
        return 'Pending';
      case 'paid':
        return 'Paid';
      case 'failed':
        return 'Failed';
      case 'refunded':
        return 'Refunded';
      default:
        return status;
    }
  }
}
