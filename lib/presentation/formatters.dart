/// Display helpers kept free of Flutter so they are trivially testable.
abstract final class Formatters {
  /// Prices are shown in Indian Rupees (INR). The API does not specify a
  /// currency, so this is a display choice.

  static const String currencySymbol = '\$';

  /// Indian numbering: `220` -> `₹220`, `19.5` -> `₹19.50`,
  /// `1250` -> `₹1,250`, `1234567` -> `₹12,34,567`.
  static String price(double value) {
    final isWhole = value == value.roundToDouble();
    final fixed = value.toStringAsFixed(isWhole ? 0 : 2);
    final parts = fixed.split('.');
    final grouped = _indianGrouping(parts.first);
    return '$currencySymbol$grouped${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  /// Last three digits form one group; the rest are grouped in pairs.
  static String _indianGrouping(String digits) {
    if (digits.length <= 3) return digits;
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final pairedHead = head.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '$pairedHead,$tail';
  }

  /// `9560.4` -> `9,560 km`.
  static String distance(double km) =>
      '${km.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} km';

  static String stops(int stops) => switch (stops) {
        0 => 'Direct',
        1 => '1 stop',
        _ => '$stops stops',
      };
}
