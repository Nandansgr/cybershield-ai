import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/alert_model.dart';
import '../database/database_helper.dart';

class AlertService extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final Uuid _uuid = const Uuid();
  final List<AlertModel> _alerts = [];
  int _unacknowledgedCount = 0;
  Timer? _cleanupTimer;
  final StreamController<AlertModel> _alertStreamController = StreamController<AlertModel>.broadcast();

  List<AlertModel> get alerts => List.unmodifiable(_alerts);
  int get unacknowledgedCount => _unacknowledgedCount;
  Stream<AlertModel> get alertStream => _alertStreamController.stream;

  AlertService() {
    _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (_) => _cleanupOldAlerts());
  }

  Future<void> loadAlerts() async {
    try {
      final maps = await _dbHelper.getAlerts(limit: 500);
      _alerts.clear();
      _alerts.addAll(maps.map((m) => AlertModel.fromMap(m)));
      _unacknowledgedCount = _alerts.where((a) => !a.acknowledged).length;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading alerts: $e');
    }
  }

  Future<AlertModel> createAlert({
    required String packetId,
    required String attackType,
    required String severity,
    required String detectionRule,
    required String description,
    required String recommendedAction,
    required double threatScore,
    required double confidence,
    required String sourceIP,
    required String destinationIP,
    required String protocol,
    required int sourcePort,
    required int destinationPort,
  }) async {
    final alert = AlertModel(
      alertId: _uuid.v4(),
      packetId: packetId,
      attackType: attackType,
      severity: severity,
      detectionRule: detectionRule,
      timestamp: DateTime.now(),
      description: description,
      recommendedAction: recommendedAction,
      threatScore: threatScore,
      confidence: confidence,
      sourceIP: sourceIP,
      destinationIP: destinationIP,
      protocol: protocol,
      sourcePort: sourcePort,
      destinationPort: destinationPort,
    );

    _alerts.insert(0, alert);
    _unacknowledgedCount++;
    _alertStreamController.add(alert);

    try {
      await _dbHelper.insertAlert(alert.toMap());
    } catch (e) {
      debugPrint('Error saving alert: $e');
    }

    if (_alerts.length > 10000) {
      _alerts.removeRange(5000, _alerts.length);
    }

    notifyListeners();
    return alert;
  }

  Future<void> acknowledgeAlert(String alertId, {String? comment}) async {
    final index = _alerts.indexWhere((a) => a.alertId == alertId);
    if (index != -1) {
      _alerts[index].acknowledged = true;
      _alerts[index].comment = comment;
      if (_unacknowledgedCount > 0) _unacknowledgedCount--;
      try {
        await _dbHelper.updateAlertAcknowledged(alertId, true, comment: comment);
      } catch (e) {
        debugPrint('Error updating alert: $e');
      }
      notifyListeners();
    }
  }

  Future<void> acknowledgeAll() async {
    for (final alert in _alerts.where((a) => !a.acknowledged)) {
      alert.acknowledged = true;
      try {
        await _dbHelper.updateAlertAcknowledged(alert.alertId, true);
      } catch (e) {
        debugPrint('Error updating alert: $e');
      }
    }
    _unacknowledgedCount = 0;
    notifyListeners();
  }

  void _cleanupOldAlerts() {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    _alerts.removeWhere((a) => a.timestamp.isBefore(cutoff) && a.acknowledged);
    notifyListeners();
  }

  List<AlertModel> getCriticalAlerts() {
    return _alerts.where((a) => a.severity == 'Critical').toList();
  }

  List<AlertModel> getAlertsBySeverity(String severity) {
    return _alerts.where((a) => a.severity == severity).toList();
  }

  List<AlertModel> getAlertsByType(String attackType) {
    return _alerts.where((a) => a.attackType == attackType).toList();
  }

  List<AlertModel> getRecentAlerts(int count) {
    return _alerts.take(count).toList();
  }

  @override
  void dispose() {
    _cleanupTimer?.cancel();
    _alertStreamController.close();
    super.dispose();
  }
}
