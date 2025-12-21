/// Application-wide constants
class AppConstants {
  AppConstants._();

  /// Database name
  static const String databaseName = 'ainki.db';

  /// Database version
  static const int databaseVersion = 1;

  /// ASCII field separator used by Anki (ASCII 31)
  static const String fieldSeparator = '\x1f';

  /// Default new cards per day
  static const int defaultNewCardsPerDay = 20;

  /// Default max reviews per day
  static const int defaultMaxReviewsPerDay = 200;

  /// Default desired retention rate for FSRS
  static const double defaultDesiredRetention = 0.9;
}
