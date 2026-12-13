import 'package:intl/intl.dart';

abstract final class Formatters {
  static final DateFormat _timestamp = DateFormat('d MMM yyyy, HH.mm', 'id_ID');

  static String compactNumber(int value) {
    if (value < 1000) return value.toString();
    return NumberFormat.compact(locale: 'id_ID').format(value);
  }

  static String timestamp(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';

    final parsed = DateTime.tryParse(isoString);
    if (parsed == null) return isoString;

    try {
      return _timestamp.format(parsed.toLocal());
    } catch (_) {
      return isoString;
    }
  }

  static String initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';

    final parts = trimmed.split(RegExp(r'\s+')).take(2);
    return parts.map((part) => part.substring(0, 1).toUpperCase()).join();
  }

  static String handle(String? username) {
    if (username == null || username.trim().isEmpty) return '';
    final cleaned = username.trim().replaceFirst(RegExp(r'^@+'), '');
    return '@$cleaned';
  }

  static String withoutAt(String? username) {
    if (username == null) return '';
    return username.trim().replaceFirst(RegExp(r'^@+'), '');
  }

  static String memberLabel(int count) => compactNumber(count);
}
