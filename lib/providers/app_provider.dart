import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/simulator/traffic_simulator.dart';
import '../core/detection/detection_engine.dart';
import '../core/services/alert_service.dart';
import '../core/database/database_helper.dart';
import '../core/ai/ai_detector.dart';
import '../core/models/alert_model.dart';
import '../core/constants/app_constants.dart';

class AppProvider extends ChangeNotifier {
  final TrafficSimulator trafficSimulator = TrafficSimulator();
  final DetectionEngine detectionEngine = DetectionEngine();
  final AlertService alertService = AlertService();
  final AIDetector aiDetector = AIDetector();
  final DatabaseHelper dbHelper = DatabaseHelper();

  bool _isAuthenticated = false;
  String _username = '';
  bool _rememberMe = false;
  bool _sessionTimedOut = false;
  DateTime? _lastActivity;
  int _simulationSpeed = 1;
  int _packetRate = 100;
  double _alarmVolume = 0.8;
  bool _notificationsEnabled = true;
  bool _autoSaveEnabled = true;
  String _exportPath = '';
  bool _isDarkMode = true;
  int _threatCount = 0;
  int _criticalCount = 0;
  String _currentAttack = 'None';
  String _threatSeverity = 'Normal';
  int _packetsGenerated = 0;
  int _packetsProcessed = 0;
  double _pps = 0;
  DateTime? _lastDetectionTime;
  AlertModel? _latestAlert;
  bool _alertBannerVisible = false;

  bool get isAuthenticated => _isAuthenticated;
  String get username => _username;
  bool get rememberMe => _rememberMe;
  bool get sessionTimedOut => _sessionTimedOut;
  int get simulationSpeed => _simulationSpeed;
  int get packetRate => _packetRate;
  double get alarmVolume => _alarmVolume;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get autoSaveEnabled => _autoSaveEnabled;
  String get exportPath => _exportPath;
  bool get isDarkMode => _isDarkMode;
  int get threatCount => _threatCount;
  int get criticalCount => _criticalCount;
  String get currentAttack => _currentAttack;
  String get threatSeverity => _threatSeverity;
  int get packetsGenerated => _packetsGenerated;
  int get packetsProcessed => _packetsProcessed;
  double get pps => _pps;
  DateTime? get lastDetectionTime => _lastDetectionTime;
  AlertModel? get latestAlert => _latestAlert;
  bool get alertBannerVisible => _alertBannerVisible;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _rememberMe = prefs.getBool(AppConstants.rememberMeKey) ?? false;
    if (_rememberMe) {
      _username = prefs.getString(AppConstants.usernameKey) ?? '';
      _isAuthenticated = true;
    }
    _simulationSpeed = prefs.getInt(AppConstants.simSpeedKey) ?? 1;
    _packetRate = prefs.getInt(AppConstants.packetRateKey) ?? 100;
    _alarmVolume = prefs.getDouble(AppConstants.alarmVolumeKey) ?? 0.8;
    _notificationsEnabled = prefs.getBool(AppConstants.notificationsKey) ?? true;
    _autoSaveEnabled = prefs.getBool(AppConstants.autoSaveKey) ?? true;
    _exportPath = prefs.getString(AppConstants.exportPathKey) ?? '';

    await aiDetector.initialize();
    await alertService.loadAlerts();

    trafficSimulator.addListener(_onTrafficUpdate);
    alertService.alertStream.listen(_onAlertReceived);

    _lastActivity = DateTime.now();
    notifyListeners();
  }

  Future<bool> login(String username, String password, bool rememberMe) async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (username.isNotEmpty && password.isNotEmpty) {
      _isAuthenticated = true;
      _username = username;
      _rememberMe = rememberMe;
      _lastActivity = DateTime.now();
      _sessionTimedOut = false;

      final prefs = await SharedPreferences.getInstance();
      if (rememberMe) {
        await prefs.setBool(AppConstants.rememberMeKey, true);
        await prefs.setString(AppConstants.usernameKey, username);
      } else {
        await prefs.remove(AppConstants.rememberMeKey);
        await prefs.remove(AppConstants.usernameKey);
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    _isAuthenticated = false;
    _username = '';
    trafficSimulator.stop();
    notifyListeners();
  }

  void checkSessionTimeout() {
    if (_isAuthenticated && _lastActivity != null) {
      final elapsed = DateTime.now().difference(_lastActivity!);
      if (elapsed.inMinutes >= 30) {
        _sessionTimedOut = true;
        _isAuthenticated = false;
        notifyListeners();
      }
    }
  }

  void updateActivity() {
    _lastActivity = DateTime.now();
    if (_sessionTimedOut) {
      _sessionTimedOut = false;
      notifyListeners();
    }
  }

  void startSimulation({String? attackType, int? intensity, int? packetRate}) {
    trafficSimulator.updateConfig(
      packetsPerSecond: packetRate ?? _packetRate,
      intensity: intensity ?? 50,
      attackType: attackType ?? 'Normal Traffic',
    );
    trafficSimulator.start();
    notifyListeners();
  }

  void stopSimulation() {
    trafficSimulator.stop();
    _currentAttack = 'None';
    _threatSeverity = 'Normal';
    notifyListeners();
  }

  void pauseSimulation() {
    trafficSimulator.pause();
    notifyListeners();
  }

  Future<void> updateSettings({
    int? simulationSpeed,
    int? packetRate,
    double? alarmVolume,
    bool? notificationsEnabled,
    bool? autoSaveEnabled,
    String? exportPath,
  }) async {
    if (simulationSpeed != null) _simulationSpeed = simulationSpeed;
    if (packetRate != null) _packetRate = packetRate;
    if (alarmVolume != null) _alarmVolume = alarmVolume;
    if (notificationsEnabled != null) _notificationsEnabled = notificationsEnabled;
    if (autoSaveEnabled != null) _autoSaveEnabled = autoSaveEnabled;
    if (exportPath != null) _exportPath = exportPath;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.simSpeedKey, _simulationSpeed);
    await prefs.setInt(AppConstants.packetRateKey, _packetRate);
    await prefs.setDouble(AppConstants.alarmVolumeKey, _alarmVolume);
    await prefs.setBool(AppConstants.notificationsKey, _notificationsEnabled);
    await prefs.setBool(AppConstants.autoSaveKey, _autoSaveEnabled);
    await prefs.setString(AppConstants.exportPathKey, _exportPath);

    trafficSimulator.updateConfig(packetsPerSecond: _packetRate);
    notifyListeners();
  }

  Future<void> resetDatabase() async {
    await dbHelper.clearAllData();
    await alertService.loadAlerts();
    _threatCount = 0;
    _criticalCount = 0;
    _packetsGenerated = 0;
    _packetsProcessed = 0;
    notifyListeners();
  }

  void _onTrafficUpdate() {
    _packetsGenerated = trafficSimulator.totalPacketsGenerated;
    _packetsProcessed = trafficSimulator.totalPacketsProcessed;
    _pps = trafficSimulator.packetsPerSecond.toDouble();
    notifyListeners();
  }

  void _onAlertReceived(AlertModel alert) {
    _threatCount++;
    _latestAlert = alert;
    _alertBannerVisible = true;
    _lastDetectionTime = alert.timestamp;
    _currentAttack = alert.attackType;
    _threatSeverity = alert.severity;

    if (alert.severity == 'Critical') {
      _criticalCount++;
    }

    notifyListeners();
  }

  void dismissAlertBanner() {
    _alertBannerVisible = false;
    notifyListeners();
  }

  void acknowledgeAlert(String alertId, {String? comment}) {
    alertService.acknowledgeAlert(alertId, comment: comment);
  }

  @override
  void dispose() {
    trafficSimulator.removeListener(_onTrafficUpdate);
    trafficSimulator.dispose();
    alertService.dispose();
    super.dispose();
  }
}
