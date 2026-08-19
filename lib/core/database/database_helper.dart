import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../config/app_config.dart';

class DatabaseHelper {
  static DatabaseHelper? _instance;
  static Database? _database;

  DatabaseHelper._internal();

  factory DatabaseHelper() {
    _instance ??= DatabaseHelper._internal();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    sqfliteFfiInit();
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, AppConfig.dbName);
    return await openDatabase(
      path,
      version: AppConfig.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      singleInstance: true,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS packets (
        packetId TEXT PRIMARY KEY,
        timestamp TEXT NOT NULL,
        sourceIP TEXT NOT NULL,
        destinationIP TEXT NOT NULL,
        sourcePort INTEGER NOT NULL,
        destinationPort INTEGER NOT NULL,
        macAddress TEXT NOT NULL,
        protocol TEXT NOT NULL,
        applicationProtocol TEXT NOT NULL,
        packetSize INTEGER NOT NULL,
        ttl INTEGER NOT NULL,
        windowSize INTEGER NOT NULL,
        sequenceNumber INTEGER NOT NULL,
        acknowledgementNumber INTEGER NOT NULL,
        tcpFlags TEXT NOT NULL,
        payloadSize INTEGER NOT NULL,
        sessionId TEXT NOT NULL,
        country TEXT NOT NULL,
        isp TEXT NOT NULL,
        operatingSystem TEXT NOT NULL,
        riskScore REAL NOT NULL,
        packetStatus TEXT NOT NULL,
        attackType TEXT,
        threatScore REAL,
        severity TEXT,
        detectionRule TEXT,
        threatDescription TEXT,
        recommendedAction TEXT,
        confidence REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS alerts (
        alertId TEXT PRIMARY KEY,
        packetId TEXT NOT NULL,
        attackType TEXT NOT NULL,
        severity TEXT NOT NULL,
        detectionRule TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        description TEXT NOT NULL,
        recommendedAction TEXT NOT NULL,
        threatScore REAL NOT NULL,
        confidence REAL NOT NULL,
        sourceIP TEXT NOT NULL,
        destinationIP TEXT NOT NULL,
        protocol TEXT NOT NULL,
        sourcePort INTEGER NOT NULL,
        destinationPort INTEGER NOT NULL,
        acknowledged INTEGER NOT NULL DEFAULT 0,
        comment TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS threat_logs (
        logId TEXT PRIMARY KEY,
        packetId TEXT NOT NULL,
        attackType TEXT NOT NULL,
        severity TEXT NOT NULL,
        detectionRule TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        status TEXT NOT NULL,
        actionTaken TEXT,
        comment TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS simulation_config (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        attackType TEXT NOT NULL,
        intensity INTEGER NOT NULL,
        durationSeconds INTEGER NOT NULL,
        targetIP TEXT NOT NULL,
        sourceIPRange TEXT NOT NULL,
        packetRate INTEGER NOT NULL,
        continuousMode INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_packets_timestamp ON packets(timestamp)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_packets_severity ON packets(severity)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_alerts_timestamp ON alerts(timestamp)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_alerts_severity ON alerts(severity)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_threat_logs_timestamp ON threat_logs(timestamp)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  }

  Future<int> insertPacket(Map<String, dynamic> packet) async {
    final db = await database;
    return await db.insert('packets', packet, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getPackets({
    int? limit,
    int? offset,
    String? orderBy,
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.query(
      'packets',
      limit: limit,
      offset: offset,
      orderBy: orderBy ?? 'timestamp DESC',
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> getPacketCount({String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM packets${where != null ? ' WHERE $where' : ''}',
      whereArgs,
    );
    final count = result.isNotEmpty ? (result.first['count'] as int) : 0;
    return count;
  }

  Future<int> insertAlert(Map<String, dynamic> alert) async {
    final db = await database;
    return await db.insert('alerts', alert, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getAlerts({
    int? limit,
    int? offset,
    String? orderBy,
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.query(
      'alerts',
      limit: limit,
      offset: offset,
      orderBy: orderBy ?? 'timestamp DESC',
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> getAlertCount({String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM alerts${where != null ? ' WHERE $where' : ''}',
      whereArgs,
    );
    final count = result.isNotEmpty ? (result.first['count'] as int) : 0;
    return count;
  }

  Future<int> updateAlertAcknowledged(String alertId, bool acknowledged, {String? comment}) async {
    final db = await database;
    return await db.update(
      'alerts',
      {
        'acknowledged': acknowledged ? 1 : 0,
        if (comment != null) 'comment': comment,
      },
      where: 'alertId = ?',
      whereArgs: [alertId],
    );
  }

  Future<int> insertThreatLog(Map<String, dynamic> log) async {
    final db = await database;
    return await db.insert('threat_logs', log, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getThreatLogs({
    int? limit,
    int? offset,
    String? orderBy,
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return await db.query(
      'threat_logs',
      limit: limit,
      offset: offset,
      orderBy: orderBy ?? 'timestamp DESC',
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<int> getThreatLogCount({String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM threat_logs${where != null ? ' WHERE $where' : ''}',
      whereArgs,
    );
    final count = result.isNotEmpty ? (result.first['count'] as int) : 0;
    return count;
  }

  Future<List<Map<String, dynamic>>> getAggregatedData(String table, String groupBy, String aggregate) async {
    final db = await database;
    return await db.rawQuery('SELECT $groupBy, $aggregate FROM $table GROUP BY $groupBy ORDER BY $aggregate DESC');
  }

  Future<List<Map<String, dynamic>>> getTimeSeriesData({
    required String table,
    required String interval,
    DateTime? startTime,
    DateTime? endTime,
  }) async {
    final db = await database;
    String whereClause = '';
    List<dynamic> args = [];
    if (startTime != null) {
      whereClause = 'WHERE timestamp >= ?';
      args.add(startTime.toIso8601String());
    }
    if (endTime != null) {
      whereClause += whereClause.isNotEmpty ? ' AND timestamp <= ?' : 'WHERE timestamp <= ?';
      args.add(endTime.toIso8601String());
    }
    return await db.rawQuery(
      "SELECT strftime('$interval', timestamp) as time, COUNT(*) as count "
      "FROM $table $whereClause GROUP BY time ORDER BY time ASC",
      args,
    );
  }

  Future<Map<String, dynamic>> getStatistics() async {
    final db = await database;
    final totalPackets = (await db.rawQuery('SELECT COUNT(*) as c FROM packets')).first['c'] as int;
    final criticalAlerts = (await db.rawQuery("SELECT COUNT(*) as c FROM alerts WHERE severity = 'Critical'")).first['c'] as int;
    final highAlerts = (await db.rawQuery("SELECT COUNT(*) as c FROM alerts WHERE severity = 'High'")).first['c'] as int;
    final totalAlerts = (await db.rawQuery('SELECT COUNT(*) as c FROM alerts')).first['c'] as int;
    final avgConfidence = (await db.rawQuery('SELECT AVG(confidence) as avg FROM alerts')).first['avg'];
    return <String, dynamic>{
      'totalPackets': totalPackets,
      'totalAlerts': totalAlerts,
      'criticalAlerts': criticalAlerts,
      'highAlerts': highAlerts,
      'avgConfidence': avgConfidence ?? 0.0,
    };
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('packets');
    await db.delete('alerts');
    await db.delete('threat_logs');
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
