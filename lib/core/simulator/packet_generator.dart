import 'dart:math';
import 'package:uuid/uuid.dart';
import '../models/packet_model.dart';
import '../constants/app_constants.dart';

class PacketGenerator {
  static final Random _random = Random();
  static final Uuid _uuid = const Uuid();
  static int _lastSequenceNumber = 1000000;

  static int _getNextSequence() {
    _lastSequenceNumber += _random.nextInt(100) + 1;
    return _lastSequenceNumber;
  }

  static String _randomPrivateIP() {
    final b = _random.nextInt(256);
    final c = _random.nextInt(256);
    return '192.168.$b.$c';
  }

  static String _randomPublicIP() {
    final a = _random.nextInt(223) + 1;
    final b = _random.nextInt(256);
    final c = _random.nextInt(256);
    final d = _random.nextInt(255) + 1;
    return '$a.$b.$c.$d';
  }

  static int _randomPort() {
    const ports = [21, 22, 23, 25, 53, 80, 110, 143, 443, 445, 993, 995, 1433, 3306, 3389, 5432, 6379, 8080, 8443, 27017, 1024, 2048, 3072, 4096, 5120, 6144, 7168, 8192, 9216, 10240, 11264, 12288, 13312, 14336, 15360, 16384, 17408, 18432, 19456, 20480, 21504, 22528, 23552, 24576, 25600, 26624, 27648, 28672, 29696, 30720, 31744, 32768, 33792, 34816, 35840, 36864, 37888, 38912, 39936, 40960, 41984, 43008, 44032, 45056, 46080, 47104, 48128, 49152, 50176, 51200, 52224, 53248, 54272, 55296, 56320, 57344, 58368, 59392, 60416, 61440, 62464, 63488];
    return ports[_random.nextInt(ports.length)];
  }

  static String _randomMAC() {
    final prefix = AppConstants.macPrefixes[_random.nextInt(AppConstants.macPrefixes.length)];
    final suffix = List.generate(3, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
    return '$prefix:$suffix';
  }

  static String _randomProtocol() {
    const protocols = ['TCP', 'UDP', 'ICMP', 'HTTP', 'HTTPS', 'FTP', 'SSH', 'SMTP', 'POP3', 'IMAP', 'DNS', 'DHCP', 'TLS', 'ARP', 'NTP', 'SNMP'];
    return protocols[_random.nextInt(protocols.length)];
  }

  static String _randomAppProtocol() {
    return AppConstants.appProtocols[_random.nextInt(AppConstants.appProtocols.length)];
  }

  static String _randomTCPFlags() {
    const flags = ['SYN', 'ACK', 'SYN-ACK', 'FIN', 'RST', 'PSH', 'URG', 'SYN-PSH', 'ACK-PSH', 'SYN-ACK-PSH'];
    return flags[_random.nextInt(flags.length)];
  }

  static String _randomCountry() {
    return AppConstants.countries[_random.nextInt(AppConstants.countries.length)];
  }

  static String _randomISP() {
    return AppConstants.ispList[_random.nextInt(AppConstants.ispList.length)];
  }

  static String _randomOS() {
    return AppConstants.osList[_random.nextInt(AppConstants.osList.length)];
  }

  static String _randomSessionId() {
    return _uuid.v4().substring(0, 8);
  }

  static int _weightedPacketSize() {
    final r = _random.nextDouble();
    if (r < 0.3) return _random.nextInt(64) + 40;
    if (r < 0.6) return _random.nextInt(200) + 64;
    if (r < 0.85) return _random.nextInt(500) + 264;
    return _random.nextInt(1000) + 764;
  }

  static double _normalRiskScore() {
    return _random.nextDouble() * 0.1;
  }

  static PacketModel generateNormalPacket() {
    final now = DateTime.now();
    final seqNum = _getNextSequence();
    final ackNum = _random.nextBool() ? 0 : seqNum + _random.nextInt(1000) + 1;
    final isPrivate = _random.nextDouble() < 0.7;

    return PacketModel(
      packetId: _uuid.v4(),
      timestamp: now,
      sourceIP: isPrivate ? _randomPrivateIP() : _randomPublicIP(),
      destinationIP: isPrivate ? _randomPublicIP() : _randomPrivateIP(),
      sourcePort: _randomPort(),
      destinationPort: _randomPort(),
      macAddress: _randomMAC(),
      protocol: _randomProtocol(),
      applicationProtocol: _randomAppProtocol(),
      packetSize: _weightedPacketSize(),
      ttl: _random.nextInt(128) + 64,
      windowSize: _random.nextInt(65535),
      sequenceNumber: seqNum,
      acknowledgementNumber: ackNum,
      tcpFlags: _randomTCPFlags(),
      payloadSize: _random.nextInt(1400),
      sessionId: _randomSessionId(),
      country: _randomCountry(),
      isp: _randomISP(),
      operatingSystem: _randomOS(),
      riskScore: _normalRiskScore(),
      packetStatus: 'Normal',
    );
  }

  static PacketModel generateAttackPacket(String attackType, {int intensity = 50}) {
    final now = DateTime.now();
    final seqNum = _getNextSequence();
    final isPrivate = _random.nextDouble() < 0.7;
    final risk = intensity / 100.0;

    double threatScore;
    String severity;
    String detectionRule;
    String threatDescription;
    String recommendedAction;
    String protocol;
    int packetSize;
    double confidence;

    switch (attackType) {
      case 'Port Scanning':
        protocol = 'TCP';
        packetSize = 40 + _random.nextInt(20);
        threatScore = 0.4 + risk * 0.4;
        confidence = 0.75 + _random.nextDouble() * 0.2;
        detectionRule = 'Port scan detected: multiple ports from single source';
        threatDescription = 'Rapid port scanning activity detected from ${isPrivate ? _randomPrivateIP() : _randomPublicIP()}';
        recommendedAction = 'Block source IP and investigate';
        severity = threatScore > 0.7 ? 'High' : 'Medium';
        break;
      case 'DDoS':
        protocol = 'TCP';
        packetSize = 40 + _random.nextInt(20);
        threatScore = 0.7 + risk * 0.3;
        confidence = 0.85 + _random.nextDouble() * 0.15;
        detectionRule = 'DDoS detection: high packet rate from multiple sources';
        threatDescription = 'Potential DDoS attack detected - abnormal traffic volume';
        recommendedAction = 'Enable DDoS mitigation, rate limit traffic';
        severity = threatScore > 0.85 ? 'Critical' : 'High';
        break;
      case 'Brute Force':
        protocol = 'SSH';
        packetSize = 60 + _random.nextInt(40);
        threatScore = 0.5 + risk * 0.4;
        confidence = 0.7 + _random.nextDouble() * 0.25;
        detectionRule = 'Brute force detection: repeated authentication attempts';
        threatDescription = 'Multiple failed login attempts from ${isPrivate ? _randomPrivateIP() : _randomPublicIP()}';
        recommendedAction = 'Enforce account lockout, enable 2FA, block source IP';
        severity = threatScore > 0.7 ? 'High' : 'Medium';
        break;
      case 'TCP SYN Flood':
        protocol = 'TCP';
        packetSize = 40 + _random.nextInt(10);
        threatScore = 0.6 + risk * 0.35;
        confidence = 0.8 + _random.nextDouble() * 0.2;
        detectionRule = 'SYN flood detected: incomplete handshakes';
        threatDescription = 'TCP SYN flood attack targeting port ${_randomPort()}';
        recommendedAction = 'Enable SYN cookies, rate limit connections';
        severity = 'High';
        break;
      case 'UDP Flood':
        protocol = 'UDP';
        packetSize = 40 + _random.nextInt(60);
        threatScore = 0.5 + risk * 0.4;
        confidence = 0.75 + _random.nextDouble() * 0.2;
        detectionRule = 'UDP flood detected: high volume UDP traffic';
        threatDescription = 'UDP flood attack in progress';
        recommendedAction = 'Rate limit UDP traffic, filter malicious sources';
        severity = 'High';
        break;
      case 'ICMP Flood':
        protocol = 'ICMP';
        packetSize = 64 + _random.nextInt(64);
        threatScore = 0.4 + risk * 0.4;
        confidence = 0.7 + _random.nextDouble() * 0.25;
        detectionRule = 'ICMP flood detected: excessive ping requests';
        threatDescription = 'ICMP echo request flood detected';
        recommendedAction = 'Disable ICMP responses, rate limit ICMP';
        severity = 'Medium';
        break;
      case 'HTTP Flood':
        protocol = 'HTTP';
        packetSize = 200 + _random.nextInt(800);
        threatScore = 0.5 + risk * 0.4;
        confidence = 0.75 + _random.nextDouble() * 0.2;
        detectionRule = 'HTTP flood detected: excessive GET/POST requests';
        threatDescription = 'HTTP application layer flood attack';
        recommendedAction = 'Rate limit HTTP requests, deploy WAF';
        severity = 'High';
        break;
      case 'Slowloris':
        protocol = 'HTTP';
        packetSize = 100 + _random.nextInt(100);
        threatScore = 0.6 + risk * 0.3;
        confidence = 0.8 + _random.nextDouble() * 0.15;
        detectionRule = 'Slowloris detected: slow HTTP headers';
        threatDescription = 'Slowloris DoS attack - keeping connections open';
        recommendedAction = 'Limit concurrent connections, reduce timeout';
        severity = 'Medium';
        break;
      case 'DNS Amplification':
        protocol = 'DNS';
        packetSize = 60 + _random.nextInt(40);
        threatScore = 0.7 + risk * 0.25;
        confidence = 0.85 + _random.nextDouble() * 0.1;
        detectionRule = 'DNS amplification detected: large DNS responses';
        threatDescription = 'DNS amplification attack with spoofed source IP';
        recommendedAction = 'Disable open DNS recursion, rate limit DNS';
        severity = 'High';
        break;
      case 'SQL Injection':
        protocol = 'HTTP';
        packetSize = 200 + _random.nextInt(800);
        threatScore = 0.8 + risk * 0.2;
        confidence = 0.85 + _random.nextDouble() * 0.15;
        detectionRule = 'SQL injection detected: malicious SQL patterns';
        threatDescription = 'SQL injection attempt in HTTP request parameters';
        recommendedAction = 'Use parameterized queries, deploy WAF';
        severity = 'Critical';
        break;
      case 'XSS':
        protocol = 'HTTP';
        packetSize = 200 + _random.nextInt(600);
        threatScore = 0.7 + risk * 0.25;
        confidence = 0.8 + _random.nextDouble() * 0.15;
        detectionRule = 'XSS detected: script injection attempt';
        threatDescription = 'Cross-site scripting attack detected in HTTP request';
        recommendedAction = 'Sanitize input, deploy WAF, use CSP headers';
        severity = 'High';
        break;
      case 'Command Injection':
        protocol = 'HTTP';
        packetSize = 150 + _random.nextInt(400);
        threatScore = 0.8 + risk * 0.2;
        confidence = 0.85 + _random.nextDouble() * 0.15;
        detectionRule = 'Command injection detected: system command patterns';
        threatDescription = 'OS command injection attempt detected';
        recommendedAction = 'Validate and sanitize all inputs';
        severity = 'Critical';
        break;
      case 'Malware Communication':
        protocol = _random.nextBool() ? 'HTTP' : 'HTTPS';
        packetSize = 100 + _random.nextInt(400);
        threatScore = 0.7 + risk * 0.3;
        confidence = 0.6 + _random.nextDouble() * 0.3;
        detectionRule = 'Malware C2 pattern detected';
        threatDescription = 'Suspicious communication pattern matching known malware behavior';
        recommendedAction = 'Isolate host, perform forensic analysis';
        severity = 'Critical';
        break;
      case 'Ransomware Beacon':
        protocol = 'HTTPS';
        packetSize = 100 + _random.nextInt(200);
        threatScore = 0.8 + risk * 0.2;
        confidence = 0.7 + _random.nextDouble() * 0.2;
        detectionRule = 'Ransomware beaconing detected';
        threatDescription = 'Periodic beaconing pattern consistent with ransomware C2';
        recommendedAction = 'Immediately isolate endpoint, initiate incident response';
        severity = 'Critical';
        break;
      case 'Data Exfiltration':
        protocol = 'HTTPS';
        packetSize = 1000 + _random.nextInt(4000);
        threatScore = 0.7 + risk * 0.3;
        confidence = 0.65 + _random.nextDouble() * 0.3;
        detectionRule = 'Data exfiltration: large outbound transfer';
        threatDescription = 'Unusually large outbound data transfer detected';
        recommendedAction = 'Block outbound connection, investigate data leak';
        severity = 'Critical';
        break;
      case 'Botnet Communication':
        protocol = _random.nextBool() ? 'HTTP' : 'DNS';
        packetSize = 80 + _random.nextInt(200);
        threatScore = 0.6 + risk * 0.3;
        confidence = 0.6 + _random.nextDouble() * 0.3;
        detectionRule = 'Botnet C2 pattern detected';
        threatDescription = 'Communication pattern matching known botnet infrastructure';
        recommendedAction = 'Block C2 domains, scan for malware';
        severity = 'High';
        break;
      case 'DNS Tunneling':
        protocol = 'DNS';
        packetSize = 200 + _random.nextInt(400);
        threatScore = 0.7 + risk * 0.25;
        confidence = 0.7 + _random.nextDouble() * 0.25;
        detectionRule = 'DNS tunneling detected: abnormal DNS queries';
        threatDescription = 'DNS tunneling activity - large/encoded DNS queries';
        recommendedAction = 'Inspect DNS logs, block suspicious domains';
        severity = 'High';
        break;
      case 'SSH Brute Force':
        protocol = 'SSH';
        packetSize = 60 + _random.nextInt(40);
        threatScore = 0.5 + risk * 0.4;
        confidence = 0.7 + _random.nextDouble() * 0.25;
        detectionRule = 'SSH brute force: multiple auth attempts';
        threatDescription = 'Repeated SSH authentication failures from single source';
        recommendedAction = 'Block IP, use key-based authentication';
        severity = threatScore > 0.7 ? 'High' : 'Medium';
        break;
      case 'Ping Sweep':
        protocol = 'ICMP';
        packetSize = 64 + _random.nextInt(20);
        threatScore = 0.3 + risk * 0.3;
        confidence = 0.6 + _random.nextDouble() * 0.3;
        detectionRule = 'Ping sweep: ICMP probes to multiple hosts';
        threatDescription = 'Network reconnaissance via ICMP ping sweep';
        recommendedAction = 'Block ICMP from external, monitor scan activity';
        severity = 'Medium';
        break;
      default:
        protocol = 'TCP';
        packetSize = _weightedPacketSize();
        threatScore = risk * 0.5;
        confidence = 0.5 + _random.nextDouble() * 0.3;
        detectionRule = 'Anomalous traffic pattern detected';
        threatDescription = 'Unusual network traffic behavior detected';
        recommendedAction = 'Investigate traffic source and destination';
        severity = threatScore > 0.6 ? 'High' : 'Medium';
    }

    final srcIP = isPrivate ? _randomPrivateIP() : _randomPublicIP();
    final dstIP = isPrivate ? _randomPublicIP() : _randomPrivateIP();
    final srcPort = _randomPort();
    final dstPort = _randomPort();

    return PacketModel(
      packetId: _uuid.v4(),
      timestamp: now,
      sourceIP: srcIP,
      destinationIP: dstIP,
      sourcePort: srcPort,
      destinationPort: dstPort,
      macAddress: _randomMAC(),
      protocol: protocol,
      applicationProtocol: protocol == 'HTTP' ? _random.nextBool() ? 'HTTP/1.1' : 'HTTP/2' : _randomAppProtocol(),
      packetSize: packetSize,
      ttl: _random.nextInt(128) + 64,
      windowSize: _random.nextInt(65535),
      sequenceNumber: _getNextSequence(),
      acknowledgementNumber: _random.nextBool() ? 0 : seqNum + _random.nextInt(1000) + 1,
      tcpFlags: _randomTCPFlags(),
      payloadSize: _random.nextInt(1400),
      sessionId: _randomSessionId(),
      country: _randomCountry(),
      isp: _randomISP(),
      operatingSystem: _randomOS(),
      riskScore: risk,
      packetStatus: 'Malicious',
      attackType: attackType,
      threatScore: threatScore,
      severity: severity,
      detectionRule: detectionRule,
      threatDescription: threatDescription,
      recommendedAction: recommendedAction,
      confidence: confidence,
    );
  }

  static List<PacketModel> generateBurst(String attackType, int count, {int intensity = 50}) {
    return List.generate(count, (_) => generateAttackPacket(attackType, intensity: intensity));
  }
}
