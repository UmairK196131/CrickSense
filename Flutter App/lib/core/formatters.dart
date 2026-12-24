import 'package:intl/intl.dart';

/// Display helpers. A missing value is shown as "-" (or "Insufficient Data"),
/// never as an invented number.
class Fmt {
  static String speed(double? kmh) => kmh == null ? '-' : '${kmh.toStringAsFixed(1)} km/h';
  static String number(double? value, {int digits = 1}) => value == null ? '-' : value.toStringAsFixed(digits);
  static String percent(double? value) => value == null ? '-' : '${value.toStringAsFixed(1)}%';
  static String consistency(double? value) => value == null ? 'Insufficient Data' : value.toStringAsFixed(1);
  static String score(double? value) => value == null ? '-' : value.toStringAsFixed(0);

  static String date(DateTime value) => DateFormat('d MMM yyyy').format(value.toLocal());
  static String dateTime(DateTime value) => DateFormat('d MMM yyyy, HH:mm').format(value.toLocal());
  static String time(DateTime value) => DateFormat('HH:mm').format(value.toLocal());
  static String shortDate(DateTime value) => DateFormat('d/M').format(value.toLocal());
  static String apiDate(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

  static String duration(int seconds) {
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
