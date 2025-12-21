import '../constants/app_constants.dart';

/// String utility functions
class StringUtils {
  StringUtils._();

  /// Split Anki field string into list of field values
  static List<String> splitFields(String fieldString) {
    return fieldString.split(AppConstants.fieldSeparator);
  }

  /// Join field values into Anki field string
  static String joinFields(List<String> fields) {
    return fields.join(AppConstants.fieldSeparator);
  }

  /// Extract text content from HTML (basic implementation)
  static String stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .trim();
  }
}
