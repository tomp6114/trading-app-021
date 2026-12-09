import 'watchlist.dart';

/// Validates watchlist names (trimmed, 1–24 chars, case-insensitively unique).
abstract final class WatchlistNameValidator {
  static const int maxLength = 24;

  static const String emptyMessage = 'Enter a watchlist name';
  static const String maxLengthMessage = 'Maximum 24 characters';
  static const String duplicateMessage = 'Watchlist name already exists';

  /// Returns an inline error message or `null` when [rawName] is valid.
  static String? validate({
    required String rawName,
    required List<Watchlist> existingLists,
    String? editingListId,
  }) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return emptyMessage;
    }
    if (trimmed.length > maxLength) {
      return maxLengthMessage;
    }
    final normalized = trimmed.toLowerCase();
    final isDuplicate = existingLists.any(
      (list) =>
          list.id != editingListId && list.name.toLowerCase() == normalized,
    );
    if (isDuplicate) {
      return duplicateMessage;
    }
    return null;
  }
}
