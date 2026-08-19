import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/packet_model.dart';
import 'packet_generator.dart';

enum TrafficPattern {
  idle,
  office,
  webBrowsing,
  videoStreaming,
  gaming,
  fileTransfers,
  cloudApplications,
  email,
  ioTDevices,
  vpn,
  attack,
}

class TrafficSimulator extends ChangeNotifier {
  bool _isRunning = false;
  bool _isPaused = false;
  TrafficPattern _currentPattern = TrafficPattern.idle;
  int _packetsPerSecond = 100;
  int _intensity = 50;
  String? _currentAttackType;
  int _totalPacketsGenerated = 0;
  int _totalPacketsProcessed = 0;
  double _cpuUsage = 0;
  double _memoryUsage = 0;
  double _networkThroughput = 0;
  double _detectionAccuracy = 98.5;
  DateTime? _lastDetectionTime;
  Timer? _simulationTimer;
  Timer? _statsTimer;
  final List<PacketModel> _packetQueue = [];
  final List<PacketModel> _processedPackets = [];
  final Random _random = Random();
  final StreamController<PacketModel> _packetStreamController = StreamController<PacketModel>.broadcast();

  bool get isRunning => _isRunning;
  bool get isPaused => _isPaused;
  TrafficPattern get currentPattern => _currentPattern;
  int get packetsPerSecond => _packetsPerSecond;
  int get intensity => _intensity;
  String? get currentAttackType => _currentAttackType;
  int get totalPacketsGenerated => _totalPacketsGenerated;
  int get totalPacketsProcessed => _totalPacketsProcessed;
  double get cpuUsage => _cpuUsage;
  double get memoryUsage => _memoryUsage;
  double get networkThroughput => _networkThroughput;
  double get detectionAccuracy => _detectionAccuracy;
  DateTime? get lastDetectionTime => _lastDetectionTime;
  List<PacketModel> get packetQueue => List.unmodifiable(_packetQueue);
  List<PacketModel> get processedPackets => List.unmodifiable(_processedPackets);
  Stream<PacketModel> get packetStream => _packetStreamController.stream;

  void updateConfig({int? packetsPerSecond, int? intensity, String? attackType, TrafficPattern? pattern}) {
    if (packetsPerSecond != null) _packetsPerSecond = packetsPerSecond;
    if (intensity != null) _intensity = intensity;
    if (attackType != null) _currentAttackType = attackType;
    if (pattern != null) _currentPattern = pattern;
    notifyListeners();
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _isPaused = false;
    _startSimulation();
    _startStatsUpdater();
    notifyListeners();
  }

  void pause() {
    if (!_isRunning) return;
    _isPaused = !_isPaused;
    if (_isPaused) {
      _simulationTimer?.cancel();
    } else {
      _startSimulation();
    }
    notifyListeners();
  }

  void stop() {
    _isRunning = false;
    _isPaused = false;
    _simulationTimer?.cancel();
    _statsTimer?.cancel();
    _simulationTimer = null;
    _statsTimer = null;
    _cpuUsage = 0;
    _memoryUsage = 0;
    _networkThroughput = 0;
    notifyListeners();
  }

  void reset() {
    stop();
    _totalPacketsGenerated = 0;
    _totalPacketsProcessed = 0;
    _packetQueue.clear();
    _processedPackets.clear();
    notifyListeners();
  }

  void _startSimulation() {
    final interval = (1000 / (_packetsPerSecond > 0 ? _packetsPerSecond : 100)).round().clamp(1, 100);
    _simulationTimer = Timer.periodic(Duration(milliseconds: interval), (_) {
      if (!_isRunning || _isPaused) return;
      _generatePackets();
    });
  }

  void _startStatsUpdater() {
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isRunning) return;
      _cpuUsage = 15 + _random.nextDouble() * 60;
      _memoryUsage = 20 + _random.nextDouble() * 50;
      _networkThroughput = _packetsPerSecond * (_random.nextDouble() * 0.5 + 0.75);
      _detectionAccuracy = 95 + _random.nextDouble() * 4.5;
      notifyListeners();
    });
  }

  void _generatePackets() {
    final packetsPerTick = (_packetsPerSecond / 20).round().clamp(1, 50);

    for (int i = 0; i < packetsPerTick; i++) {
      PacketModel packet;
      final attackProb = _getAttackProbability();

      if (_random.nextDouble() < attackProb && _currentAttackType != null) {
        packet = PacketGenerator.generateAttackPacket(_currentAttackType!, intensity: _intensity);
      } else {
        packet = PacketGenerator.generateNormalPacket();
      }

      _totalPacketsGenerated++;
      _packetQueue.add(packet);
      _packetStreamController.add(packet);

      if (_packetQueue.length > 10000) {
        final processed = _packetQueue.take(5000).toList();
        _processedPackets.addAll(processed);
        _packetQueue.removeRange(0, 5000);
        if (_processedPackets.length > 100000) {
          _processedPackets.removeRange(0, 50000);
        }
      }
    }

    _totalPacketsProcessed += packetsPerTick;
    notifyListeners();
  }

  double _getAttackProbability() {
    switch (_currentPattern) {
      case TrafficPattern.idle:
        return 0.01;
      case TrafficPattern.office:
        return 0.05;
      case TrafficPattern.webBrowsing:
        return 0.03;
      case TrafficPattern.videoStreaming:
        return 0.02;
      case TrafficPattern.gaming:
        return 0.04;
      case TrafficPattern.fileTransfers:
        return 0.06;
      case TrafficPattern.cloudApplications:
        return 0.05;
      case TrafficPattern.email:
        return 0.03;
      case TrafficPattern.ioTDevices:
        return 0.08;
      case TrafficPattern.vpn:
        return 0.04;
      case TrafficPattern.attack:
        return 0.6 + (_intensity / 100.0) * 0.35;
    }
  }

  bool get hasMaliciousPackets => _packetQueue.any((p) => p.packetStatus == 'Malicious');

  List<PacketModel> getRecentPackets(int count) {
    final all = [..._packetQueue.reversed, ..._processedPackets.reversed];
    return all.take(count).toList();
  }

  List<PacketModel> getMaliciousPackets() {
    return [..._packetQueue.where((p) => p.packetStatus == 'Malicious'), ..._processedPackets.where((p) => p.packetStatus == 'Malicious')];
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    _statsTimer?.cancel();
    _packetStreamController.close();
    super.dispose();
  }
}
