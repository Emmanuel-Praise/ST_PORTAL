// lib/utils/json_utils.dart
class JsonUtils {
  static String parseString(dynamic value, {String defaultValue = ''}) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    return value.toString();
  }

  static int parseInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value) ?? defaultValue;
    }
    if (value is double) {
      return value.toInt();
    }
    if (value is bool) {
      return value ? 1 : 0;
    }
    return defaultValue;
  }

  static double parseDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? defaultValue;
    }
    return defaultValue;
  }

  static bool parseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is int) {
      return value == 1;
    }
    return defaultValue;
  }

  static DateTime? parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      try {
        // Handle various date formats
        if (value.contains('T')) {
          return DateTime.parse(value);
        } else if (value.contains('-')) {
          // Try adding time if missing
          return DateTime.parse('${value}T00:00:00Z');
        } else if (value.contains('/')) {
          // Handle dd/MM/yyyy format
          final parts = value.split('/');
          if (parts.length == 3) {
            return DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          }
        }
      } catch (e) {
        print('Error parsing DateTime: $value, error: $e');
        return null;
      }
    }
    return null;
  }

  static DateTime parseDateTimeWithDefault(dynamic value, DateTime defaultValue) {
    return parseDateTime(value) ?? defaultValue;
  }
}