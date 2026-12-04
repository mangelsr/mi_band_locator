/// Validates and normalizes Bluetooth MAC addresses (AA:BB:CC:DD:EE:FF).
abstract final class MacAddressValidator {
  static String? normalize(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll('-', ':');
    final macRegex = RegExp(r'^([0-9A-F]{2}:){5}[0-9A-F]{2}$');
    if (macRegex.hasMatch(cleaned)) {
      return cleaned;
    }

    final hexOnly = cleaned.replaceAll(':', '');
    if (RegExp(r'^[0-9A-F]{12}$').hasMatch(hexOnly)) {
      final parts = <String>[];
      for (var i = 0; i < 12; i += 2) {
        parts.add(hexOnly.substring(i, i + 2));
      }
      return parts.join(':');
    }

    return null;
  }
}
