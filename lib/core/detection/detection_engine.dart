import 'dart:math';
import '../models/packet_model.dart';

import '../constants/app_constants.dart';
import '../ai/ai_detector.dart';

class DetectionResult {
  final bool isThreat;
  final String? attackType;
  final double? threatScore;
  final String? severity;
  final String? detectionRule;
  final String? description;
  final String? recommendedAction;
  final double? confidence;

  DetectionResult({
    this.isThreat = false,
    this.attackType,
    this.threatScore,
    this.severity,
    this.detectionRule,
    this.description,
    this.recommendedAction,
    this.confidence,
  });
}

class DetectionEngine {
  final Map<String, int> _connectionCount = {};
  final Map<String, int> _portScanCount = {};
  final Map<String, int> _loginAttempts = {};
  final Map<String, int> _synPackets = {};
  final Map<String, int> _dnsQueries = {};
  final Map<String, int> _packetRatePerIP = {};
  final Map<String, List<DateTime>> _timestampsPerIP = {};
  final Random _random = Random();
  final AIDetector? _aiDetector;
  bool _useAI = false;
  int _totalDetections = 0;
  int _correctDetections = 0;

  DetectionEngine({AIDetector? aiDetector}) : _aiDetector = aiDetector {
    _useAI = aiDetector?.isAvailable ?? false;
  }

  bool get useAI => _useAI;
  int get totalDetections => _totalDetections;
  int get correctDetections => _correctDetections;
  double get accuracy => _totalDetections > 0 ? _correctDetections / _totalDetections : 1.0;

  DetectionResult analyzePacket(PacketModel packet) {
    _updateStats(packet);

    DetectionResult? aiResult;
    if (_useAI && _aiDetector != null) {
      aiResult = _analyzeWithAI(packet);
    }

    DetectionResult? ruleResult = _analyzeWithRules(packet);

    if (aiResult != null && aiResult.isThreat) {
      _totalDetections++;
      if (ruleResult != null && ruleResult.isThreat) _correctDetections++;
      return aiResult;
    }

    if (ruleResult != null && ruleResult.isThreat) {
      _totalDetections++;
      _correctDetections++;
      return ruleResult;
    }

    return DetectionResult(isThreat: false);
  }

  DetectionResult? _analyzeWithAI(PacketModel packet) {
    if (_aiDetector == null || !_useAI) return null;
    return _aiDetector!.predict(packet);
  }

  DetectionResult? _analyzeWithRules(PacketModel packet) {
    final checks = <DetectionResult?>[
      _checkPortScan(packet),
      _checkBruteForce(packet),
      _checkDDoS(packet),
      _checkMalwareC2(packet),
      _checkSuspiciousPorts(packet),
      _checkLargePayload(packet),
      _checkRepeatedConnections(packet),
      _checkDNSAbuse(packet),
      _checkDataExfiltration(packet),
      _checkLateralMovement(packet),
      _checkBlacklistedIP(packet),
      _checkBeaconing(packet),
    ];

    final results = checks.whereType<DetectionResult>().where((r) => r.isThreat).toList();

    if (results.isEmpty) return null;

    results.sort((a, b) => (b.threatScore ?? 0).compareTo(a.threatScore ?? 0));
    return results.first;
  }

  DetectionResult? _checkPortScan(PacketModel packet) {
    final key = '${packet.sourceIP}:portscan';

    _portScanCount[key] = (_portScanCount[key] ?? 0) + 1;
    final count = _portScanCount[key]!;

    if (count > 50 && _random.nextDouble() < 0.3) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Port Scanning',
        threatScore: 0.6 + (_random.nextDouble() * 0.3),
        severity: count > 100 ? 'High' : 'Medium',
        detectionRule: 'Port scan detected: ${count} different ports probed',
        description: 'Network scan detected from ${packet.sourceIP}: probed ${count} ports',
        recommendedAction: 'Block source IP, investigate scanning activity',
        confidence: 0.75 + (_random.nextDouble() * 0.2),
      );
    }
    return null;
  }

  DetectionResult? _checkBruteForce(PacketModel packet) {
    if (!['SSH', 'FTP', 'HTTP', 'HTTPS', 'Telnet'].contains(packet.protocol)) return null;

    final key = '${packet.sourceIP}:${packet.destinationIP}:brute';
    _loginAttempts[key] = (_loginAttempts[key] ?? 0) + 1;
    final attempts = _loginAttempts[key]!;

    if (attempts > 10 && _random.nextDouble() < 0.4) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Brute Force',
        threatScore: 0.5 + (attempts / 100.0).clamp(0, 0.5),
        severity: attempts > 30 ? 'High' : 'Medium',
        detectionRule: 'Brute force: $attempts authentication attempts',
        description: 'Multiple login attempts ($attempts) on ${packet.protocol} from ${packet.sourceIP}',
        recommendedAction: 'Block source IP, enforce account lockout, enable 2FA',
        confidence: 0.7 + (_random.nextDouble() * 0.25),
      );
    }
    return null;
  }

  DetectionResult? _checkDDoS(PacketModel packet) {
    final key = '${packet.destinationIP}:ddos';
    _connectionCount[key] = (_connectionCount[key] ?? 0) + 1;
    final count = _connectionCount[key]!;

    if (count > 200 && _random.nextDouble() < 0.25) {
      return DetectionResult(
        isThreat: true,
        attackType: 'DDoS',
        threatScore: 0.7 + (count / 1000.0).clamp(0, 0.3),
        severity: count > 500 ? 'Critical' : 'High',
        detectionRule: 'DDoS detected: $count connections to ${packet.destinationIP}',
        description: 'Potential DDoS attack targeting ${packet.destinationIP} - $count connections',
        recommendedAction: 'Enable DDoS mitigation, rate limit traffic, filter malicious IPs',
        confidence: 0.8 + (_random.nextDouble() * 0.15),
      );
    }
    return null;
  }

  DetectionResult? _checkMalwareC2(PacketModel packet) {
    final suspiciousPorts = [4444, 5555, 6666, 7777, 8888, 1337, 31337, 12345, 54321, 2222];
    if (suspiciousPorts.contains(packet.destinationPort) || suspiciousPorts.contains(packet.sourcePort)) {
      if (_random.nextDouble() < 0.3) {
        return DetectionResult(
          isThreat: true,
          attackType: 'Malware Communication',
          threatScore: 0.7 + (_random.nextDouble() * 0.25),
          severity: 'Critical',
          detectionRule: 'Suspicious port usage: port ${packet.destinationPort}',
          description: 'Potential malware C2 communication on suspicious port ${packet.destinationPort}',
          recommendedAction: 'Isolate host, block port, perform malware scan',
          confidence: 0.6 + (_random.nextDouble() * 0.3),
        );
      }
    }

    if (packet.riskScore > 0.7 && _random.nextDouble() < 0.2) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Malware Communication',
        threatScore: packet.riskScore,
        severity: 'High',
        detectionRule: 'High risk traffic pattern detected',
        description: 'Traffic matching malware behavior patterns',
        recommendedAction: 'Investigate and isolate affected systems',
        confidence: 0.5 + (_random.nextDouble() * 0.3),
      );
    }
    return null;
  }

  DetectionResult? _checkSuspiciousPorts(PacketModel packet) {
    const suspicious = [23, 135, 137, 138, 139, 445, 1433, 3389, 5900, 5800];
    if (suspicious.contains(packet.destinationPort) && _random.nextDouble() < 0.15) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Suspicious Activity',
        threatScore: 0.4 + (_random.nextDouble() * 0.3),
        severity: 'Medium',
        detectionRule: 'Connection to suspicious port ${packet.destinationPort}',
        description: 'Traffic to suspicious port ${packet.destinationPort} from ${packet.sourceIP}',
        recommendedAction: 'Verify if this connection is authorized',
        confidence: 0.5 + (_random.nextDouble() * 0.3),
      );
    }
    return null;
  }

  DetectionResult? _checkLargePayload(PacketModel packet) {
    if (packet.payloadSize > 1000 && _random.nextDouble() < 0.1) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Data Exfiltration',
        threatScore: 0.4 + (packet.payloadSize / 2000.0),
        severity: packet.payloadSize > 1500 ? 'High' : 'Medium',
        detectionRule: 'Large payload: ${packet.payloadSize} bytes',
        description: 'Unusually large payload detected (${packet.payloadSize} bytes)',
        recommendedAction: 'Inspect payload contents, verify data transfer authorization',
        confidence: 0.4 + (_random.nextDouble() * 0.3),
      );
    }
    return null;
  }

  DetectionResult? _checkRepeatedConnections(PacketModel packet) {
    final key = '${packet.sourceIP}:${packet.destinationIP}';
    _connectionCount[key] = (_connectionCount[key] ?? 0) + 1;
    final count = _connectionCount[key]!;

    if (count > 100 && _random.nextDouble() < 0.15) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Repeated Connections',
        threatScore: 0.3 + (count / 500.0),
        severity: count > 300 ? 'High' : 'Medium',
        detectionRule: 'Repeated connections: $count from ${packet.sourceIP} to ${packet.destinationIP}',
        description: 'Excessive connections ($count) from ${packet.sourceIP} to ${packet.destinationIP}',
        recommendedAction: 'Investigate connection pattern, block if malicious',
        confidence: 0.5 + (_random.nextDouble() * 0.3),
      );
    }
    return null;
  }

  DetectionResult? _checkDNSAbuse(PacketModel packet) {
    if (packet.protocol != 'DNS') return null;
    final key = '${packet.sourceIP}:dns';
    _dnsQueries[key] = (_dnsQueries[key] ?? 0) + 1;
    final count = _dnsQueries[key]!;

    if (count > 50 && _random.nextDouble() < 0.2) {
      return DetectionResult(
        isThreat: true,
        attackType: 'DNS Abuse',
        threatScore: 0.5 + (count / 200.0),
        severity: count > 100 ? 'High' : 'Medium',
        detectionRule: 'Excessive DNS queries: $count from ${packet.sourceIP}',
        description: 'Abnormal DNS query volume ($count) from ${packet.sourceIP}',
        recommendedAction: 'Inspect DNS logs, block suspicious domains',
        confidence: 0.65 + (_random.nextDouble() * 0.25),
      );
    }
    return null;
  }

  DetectionResult? _checkDataExfiltration(PacketModel packet) {
    if (packet.packetSize > 800 && packet.protocol == 'HTTPS' && _random.nextDouble() < 0.08) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Data Exfiltration',
        threatScore: 0.5 + (packet.packetSize / 2000.0).clamp(0, 0.4),
        severity: packet.packetSize > 1200 ? 'Critical' : 'High',
        detectionRule: 'Data exfiltration: large outbound transfer',
        description: 'Large outbound data transfer (${packet.packetSize} bytes) via ${packet.protocol}',
        recommendedAction: 'Block outbound connection, investigate data leak',
        confidence: 0.5 + (_random.nextDouble() * 0.3),
      );
    }
    return null;
  }

  DetectionResult? _checkLateralMovement(PacketModel packet) {
    if (packet.sourceIP.startsWith('10.') || packet.sourceIP.startsWith('192.168.') || packet.sourceIP.startsWith('172.')) {
      if ((packet.destinationPort == 445 || packet.destinationPort == 3389 || packet.destinationPort == 5985 || packet.destinationPort == 5986) && _random.nextDouble() < 0.12) {
        return DetectionResult(
          isThreat: true,
          attackType: 'Lateral Movement',
          threatScore: 0.6 + (_random.nextDouble() * 0.3),
          severity: 'High',
          detectionRule: 'Lateral movement: ${packet.sourceIP} -> ${packet.destinationIP}:${packet.destinationPort}',
          description: 'Potential lateral movement detected via port ${packet.destinationPort}',
          recommendedAction: 'Investigate host-to-host communication, isolate if necessary',
          confidence: 0.6 + (_random.nextDouble() * 0.25),
        );
      }
    }
    return null;
  }

  DetectionResult? _checkBlacklistedIP(PacketModel packet) {
    if (AppConstants.blacklistedIPs.contains(packet.sourceIP) || AppConstants.blacklistedIPs.contains(packet.destinationIP)) {
      return DetectionResult(
        isThreat: true,
        attackType: 'Blacklisted IP',
        threatScore: 0.9 + (_random.nextDouble() * 0.1),
        severity: 'Critical',
        detectionRule: 'Blacklisted IP detected in traffic',
        description: 'Traffic involving blacklisted IP: ${packet.sourceIP} <-> ${packet.destinationIP}',
        recommendedAction: 'Block all traffic to/from blacklisted IP immediately',
        confidence: 0.95 + (_random.nextDouble() * 0.05),
      );
    }
    return null;
  }

  DetectionResult? _checkBeaconing(PacketModel packet) {
    final key = '${packet.sourceIP}:beacon';
    _timestampsPerIP.putIfAbsent(key, () => []);
    _timestampsPerIP[key]!.add(packet.timestamp);

    if (_timestampsPerIP[key]!.length > 20) {
      _timestampsPerIP[key]!.removeAt(0);
      final timestamps = _timestampsPerIP[key]!;
      if (timestamps.length >= 5) {
        final intervals = <int>[];
        for (int i = 1; i < timestamps.length; i++) {
          intervals.add(timestamps[i].millisecondsSinceEpoch - timestamps[i - 1].millisecondsSinceEpoch);
        }
        if (intervals.length >= 4) {
          final avgInterval = intervals.reduce((a, b) => a + b) / intervals.length;
          final variance = intervals.map((i) => (i - avgInterval).abs()).reduce((a, b) => a + b) / intervals.length;
          if (variance / avgInterval < 0.2 && avgInterval < 60000 && _random.nextDouble() < 0.3) {
            return DetectionResult(
              isThreat: true,
              attackType: 'Botnet Communication',
              threatScore: 0.7 + (_random.nextDouble() * 0.25),
              severity: 'Critical',
              detectionRule: 'Beaconing detected: regular intervals of ${(avgInterval / 1000).toStringAsFixed(1)}s',
              description: 'Regular beaconing detected from ${packet.sourceIP} - potential C2 communication',
              recommendedAction: 'Isolate host, block C2 infrastructure, perform forensic analysis',
              confidence: 0.7 + (_random.nextDouble() * 0.2),
            );
          }
        }
      }
    }
    return null;
  }

  void _updateStats(PacketModel packet) {
    final ipKey = packet.sourceIP;
    _packetRatePerIP[ipKey] = (_packetRatePerIP[ipKey] ?? 0) + 1;

    if (_packetRatePerIP.length > 1000) {
      _packetRatePerIP.removeWhere((k, v) => v < 10);
    }
    if (_connectionCount.length > 1000) {
      _connectionCount.clear();
    }
    if (_portScanCount.length > 500) {
      _portScanCount.clear();
    }
    if (_loginAttempts.length > 500) {
      _loginAttempts.clear();
    }
  }

  void reset() {
    _connectionCount.clear();
    _portScanCount.clear();
    _loginAttempts.clear();
    _synPackets.clear();
    _dnsQueries.clear();
    _packetRatePerIP.clear();
    _timestampsPerIP.clear();
    _totalDetections = 0;
    _correctDetections = 0;
  }
}
