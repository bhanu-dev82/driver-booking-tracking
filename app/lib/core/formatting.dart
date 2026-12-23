import 'package:intl/intl.dart';

String formatDateTime(DateTime time) =>
    DateFormat('EEE d MMM, h:mm a').format(time.toLocal());

String formatClock(DateTime time) =>
    DateFormat('h:mm:ss a').format(time.toLocal());

/// `9000000001`, `90000 00001` or `+91 90000 00001`. The backend applies the same rule.
bool isValidPhone(String input) {
  final compact = input.replaceAll(RegExp(r'[\s()-]'), '');
  return RegExp(r'^(\d{10}|\+[1-9]\d{9,14})$').hasMatch(compact);
}
