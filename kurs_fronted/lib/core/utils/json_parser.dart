class JsonParser {
  /// Безопасно парсит int значение из JSON
  static int parseInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      // Убираем возможные пробелы и пытаемся парсить
      final trimmedValue = value.trim();
      if (trimmedValue.isEmpty) return defaultValue;
      return int.tryParse(trimmedValue) ?? defaultValue;
    }
    // Попробуем преобразовать в строку и затем в int
    try {
      final stringValue = value.toString().trim();
      if (stringValue.isEmpty) return defaultValue;
      return int.tryParse(stringValue) ?? defaultValue;
    } catch (e) {
      print('⚠️ Ошибка парсинга int из $value: $e');
      return defaultValue;
    }
  }

  /// Безопасно парсит nullable int значение из JSON
  static int? parseNullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final trimmedValue = value.trim();
      if (trimmedValue.isEmpty) return null;
      return int.tryParse(trimmedValue);
    }
    try {
      final stringValue = value.toString().trim();
      if (stringValue.isEmpty) return null;
      return int.tryParse(stringValue);
    } catch (e) {
      print('⚠️ Ошибка парсинга nullable int из $value: $e');
      return null;
    }
  }

  /// Безопасно парсит double значение из JSON
  static double parseDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? defaultValue;
    }
    return defaultValue;
  }

  /// Безопасно парсит String значение из JSON
  static String parseString(dynamic value, {String? defaultValue = ''}) {
    if (value == null) return defaultValue ?? '';
    if (value is String) return value;
    return value.toString();
  }

  /// Безопасно парсит nullable String значение из JSON
  static String? parseNullableString(dynamic value) {
    if (value == null) return null;
    if (value is String && value.isEmpty) return null;
    if (value is String) return value;
    final str = value.toString();
    return str.isEmpty ? null : str;
  }

  /// Безопасно парсит DateTime значение из JSON
  static DateTime? parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// Безопасно парсит nullable DateTime значение из JSON
  static DateTime? parseNullableDateTime(dynamic value) {
    return parseDateTime(value);
  }

  /// Безопасно парсит bool значение из JSON
  static bool parseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    return defaultValue;
  }

  /// Безопасно парсит nullable bool значение из JSON
  static bool? parseNullableBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    return null;
  }
}
