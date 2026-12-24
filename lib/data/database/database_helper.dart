import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../utils/app_logger.dart';

class DatabaseHelper {

  static const String dbName = 'appplanning.db';
  static const int dbVersion = 1;

  // Table names
  static const String eventsTable = 'events';
  static const String habitsTable = 'habits';
  static const String usersTable = 'users';
  static const String dayInfoTable = 'day_info';

  // Events columns
  static const String colEventId = 'id';
  static const String colEventTitle = 'title';
  static const String colEventDescription = 'description';
  static const String colEventStartTime = 'start_time';
  static const String colEventEndTime = 'end_time';
  static const String colEventColor = 'color';
  static const String colEventTags = 'tags'; // JSON array
  static const String colEventCompleted = 'is_completed';
  static const String colEventReminders = 'reminders';
  static const String colEventIsRecurring = 'is_recurring';
  static const String colEventRecurrencePattern = 'recurrence_pattern';
  static const String colEventCategory = 'category';
  static const String colEventCreatedAt = 'created_at';
  static const String colEventBackground = 'background';  // 👈 THÊM DÒ NÀY
  static const String colEventOpacity = 'opacity';
  static const String colEventIsDeleted = 'is_deleted'; // 👈 THÊM
  static const String colEventDeletedAt = 'deleted_at'; 

  // Habits columns
  static const String colHabitId = 'id';
  static const String colHabitName = 'name';
  static const String colHabitDescription = 'description';
  static const String colHabitCategory = 'category';
  static const String colHabitFrequency = 'frequency';
  static const String colHabitFrequencyType = 'frequency_type';
  static const String colHabitCreatedAt = 'created_at';
  static const String colHabitCompletedDates = 'completed_dates'; // JSON array
  static const String colHabitIsActive = 'is_active';
  static const String colHabitStreakCount = 'streak_count';

  // Users columns
  static const String colUserId = 'id';
  static const String colUserEmail = 'email';
  static const String colUserName = 'name';
  static const String colUserAvatar = 'avatar';
  static const String colUserCreatedAt = 'created_at';
  static const String colUserIsLoggedIn = 'is_logged_in';
  static const String colUserThemeMode = 'theme_mode';
  static const String colUserLanguage = 'language';

  // DayInfo columns
  static const String colDayInfoId = 'id';
  static const String colDayInfoDate = 'date';
  static const String colDayInfoDayName = 'day_name';
  static const String colDayInfoEmotion = 'emotion';

  static Database? _database;


  static const String colEventGoogleId = 'google_event_id'; // 👈 THÊM
  static const String colEventUserId = 'user_id';

  Future<Database> get database async {
    _database ??= await _initializeDatabase();
    return _database!;
  }

  Future<Database> _initializeDatabase() async {
    final String dbPath = join(await getDatabasesPath(), dbName);
    return openDatabase(
      dbPath,
      version: dbVersion,
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Events table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $eventsTable (
        $colEventId TEXT PRIMARY KEY,
        $colEventUserId TEXT DEFAULT 'guest', -- 👈 THÊM
        $colEventGoogleId TEXT, 
        $colEventTitle TEXT NOT NULL,
        $colEventDescription TEXT,
        $colEventStartTime TEXT NOT NULL,
        $colEventEndTime TEXT NOT NULL,
        $colEventColor INTEGER NOT NULL,
        $colEventTags TEXT,
        $colEventCompleted INTEGER DEFAULT 0,
        $colEventReminders TEXT,
        $colEventIsRecurring INTEGER DEFAULT 0,
        $colEventRecurrencePattern TEXT,
        $colEventCategory TEXT DEFAULT 'other',
        $colEventCreatedAt TEXT NOT NULL,
        $colEventBackground TEXT,
        $colEventOpacity REAL DEFAULT 0.5,
        $colEventIsDeleted INTEGER DEFAULT 0, 
        $colEventDeletedAt TEXT 
      )
    ''');

    // Create index on startTime for faster queries
    await db.execute(
      'CREATE INDEX idx_event_start_time ON $eventsTable($colEventStartTime)',
    );

    // Habits table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $habitsTable (
        $colHabitId TEXT PRIMARY KEY,
        $colHabitName TEXT NOT NULL,
        $colHabitDescription TEXT,
        $colHabitCategory TEXT NOT NULL,
        $colHabitFrequency INTEGER DEFAULT 1,
        $colHabitFrequencyType TEXT DEFAULT 'daily',
        $colHabitCreatedAt TEXT NOT NULL,
        $colHabitCompletedDates TEXT,
        $colHabitIsActive INTEGER DEFAULT 1,
        $colHabitStreakCount INTEGER DEFAULT 0
      )
    ''');

    // Users table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $usersTable (
        $colUserId TEXT PRIMARY KEY,
        $colUserEmail TEXT NOT NULL,
        $colUserName TEXT NOT NULL,
        $colUserAvatar TEXT,
        $colUserCreatedAt TEXT NOT NULL,
        $colUserIsLoggedIn INTEGER DEFAULT 0,
        $colUserThemeMode TEXT DEFAULT 'light',
        $colUserLanguage TEXT DEFAULT 'vi'
      )
    ''');

    // DayInfo table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $dayInfoTable (
        $colDayInfoId INTEGER PRIMARY KEY AUTOINCREMENT,
        $colDayInfoDate TEXT NOT NULL UNIQUE,
        $colDayInfoDayName TEXT,
        $colDayInfoEmotion TEXT
      )
    ''');

    AppLogger.info('Database tables created successfully');
  }

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    // Implement future database migrations here
    if (oldVersion < newVersion) {
      AppLogger.info('Database upgraded from version $oldVersion to $newVersion');
    }
  }

  // ============================================================================
  // EVENTS OPERATIONS
  // ============================================================================
  Future<int> insertEvent(Map<String, dynamic> eventData) async {
    final db = await database;
    return await db.insert(
      eventsTable,
      eventData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

Future<List<Map<String, dynamic>>> getEventsByUserId(String userId) async {
    final db = await database;
    return await db.query(
      eventsTable,
      where: '$colEventUserId = ?',
      whereArgs: [userId],
    );
  }


  Future<int> updateEvent(Map<String, dynamic> eventData, String eventId) async {
    final db = await database;
    return await db.update(
      eventsTable,
      eventData,
      where: '$colEventId = ?',
      whereArgs: [eventId],
    );
  }

  Future<int> deleteEvent(String eventId) async {
    final db = await database;
    return await db.delete(
      eventsTable,
      where: '$colEventId = ?',
      whereArgs: [eventId],
    );
  }

  Future<Map<String, dynamic>?> getEvent(String eventId) async {
    final db = await database;
    final result = await db.query(
      eventsTable,
      where: '$colEventId = ?',
      whereArgs: [eventId],
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAllEvents() async {
    final db = await database;
    return await db.query(
      eventsTable,
      orderBy: '$colEventStartTime ASC',
    );
  }

  Future<List<Map<String, dynamic>>> getEventsForDate(DateTime date) async {
    final db = await database;
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    
    return await db.rawQuery('''
      SELECT * FROM $eventsTable
      WHERE DATE($colEventStartTime) = ? AND $colEventIsDeleted = 0
      ORDER BY $colEventStartTime ASC
    ''', [dateStr]);
  }

  Future<List<Map<String, dynamic>>> getEventsForDateRange(DateTime start, DateTime end) async {
    final db = await database;
    return await db.query(
      eventsTable,
      where: '$colEventStartTime >= ? AND $colEventStartTime <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: '$colEventStartTime ASC',
    );
  }

  // ============================================================================
  // HABITS OPERATIONS
  // ============================================================================
  Future<int> insertHabit(Map<String, dynamic> habitData) async {
    final db = await database;
    return await db.insert(
      habitsTable,
      habitData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateHabit(Map<String, dynamic> habitData, String habitId) async {
    final db = await database;
    return await db.update(
      habitsTable,
      habitData,
      where: '$colHabitId = ?',
      whereArgs: [habitId],
    );
  }

  Future<int> deleteHabit(String habitId) async {
    final db = await database;
    return await db.delete(
      habitsTable,
      where: '$colHabitId = ?',
      whereArgs: [habitId],
    );
  }

  Future<Map<String, dynamic>?> getHabit(String habitId) async {
    final db = await database;
    final result = await db.query(
      habitsTable,
      where: '$colHabitId = ?',
      whereArgs: [habitId],
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getAllHabits() async {
    final db = await database;
    return await db.query(
      habitsTable,
      orderBy: '$colHabitCreatedAt DESC',
    );
  }

  // ============================================================================
  // USERS OPERATIONS
  // ============================================================================
  Future<int> insertUser(Map<String, dynamic> userData) async {
    final db = await database;
    return await db.insert(
      usersTable,
      userData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateUser(Map<String, dynamic> userData, String userId) async {
    final db = await database;
    return await db.update(
      usersTable,
      userData,
      where: '$colUserId = ?',
      whereArgs: [userId],
    );
  }

  Future<Map<String, dynamic>?> getUser(String userId) async {
    final db = await database;
    final result = await db.query(
      usersTable,
      where: '$colUserId = ?',
      whereArgs: [userId],
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getCurrentUser() async {
    final db = await database;
    final result = await db.query(
      usersTable,
      where: '$colUserIsLoggedIn = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // ============================================================================
  // DAY INFO OPERATIONS
  // ============================================================================
  Future<int> insertDayInfo(Map<String, dynamic> dayInfoData) async {
    final db = await database;
    return await db.insert(
      dayInfoTable,
      dayInfoData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateDayInfo(Map<String, dynamic> dayInfoData, String date) async {
    final db = await database;
    return await db.update(
      dayInfoTable,
      dayInfoData,
      where: '$colDayInfoDate = ?',
      whereArgs: [date],
    );
  }

  Future<Map<String, dynamic>?> getDayInfo(String date) async {
    final db = await database;
    final result = await db.query(
      dayInfoTable,
      where: '$colDayInfoDate = ?',
      whereArgs: [date],
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  // ============================================================================
  // DATABASE UTILITIES
  // ============================================================================
  Future<void> clearAllTables() async {
    final db = await database;
    await db.delete(eventsTable);
    await db.delete(habitsTable);
    await db.delete(usersTable);
    await db.delete(dayInfoTable);
    AppLogger.info('All database tables cleared');
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      AppLogger.info('Database closed');
    }
  }

  Future<Map<String, dynamic>> getDatabaseStats() async {
    final db = await database;
    final eventCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $eventsTable'),
    ) ?? 0;
    final habitCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $habitsTable'),
    ) ?? 0;
    final userCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $usersTable'),
    ) ?? 0;
    final dayInfoCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $dayInfoTable'),
    ) ?? 0;

    return {
      'events': eventCount,
      'habits': habitCount,
      'users': userCount,
      'dayInfo': dayInfoCount,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
}
