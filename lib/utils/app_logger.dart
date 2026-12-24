import 'package:logging/logging.dart';

/// 📋 Centralized logging utility for the application
class AppLogger {
  static final _logger = Logger('AppPlanning');

  static void init() {
    Logger.root.level = Level.ALL;
    Logger.root.onRecord.listen((record) {
      // Format: [LEVEL] LoggerName: Message
      AppLogger.info('${record.level.name}: ${record.loggerName} - ${record.message}');
      if (record.error != null) {
        AppLogger.error('Error: ${record.error}');
        if (record.stackTrace != null) {
          AppLogger.info('StackTrace: ${record.stackTrace}');
        }
      }
    });
  }

  static void info(String message) => _logger.info(message);
  static void warning(String message) => _logger.warning(message);
  static void severe(String message) => _logger.severe(message);
  static void fine(String message) => _logger.fine(message);
  static void finer(String message) => _logger.finer(message);
  static void finest(String message) => _logger.finest(message);

  /// Logs error with optional stack trace
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    _logger.log(Level.SEVERE, message, error, stackTrace);
  }
}
