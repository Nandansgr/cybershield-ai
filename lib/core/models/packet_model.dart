class PacketModel {
  final String packetId;
  final DateTime timestamp;
  final String sourceIP;
  final String destinationIP;
  final int sourcePort;
  final int destinationPort;
  final String macAddress;
  final String protocol;
  final String applicationProtocol;
  final int packetSize;
  final int ttl;
  final int windowSize;
  final int sequenceNumber;
  final int acknowledgementNumber;
  final String tcpFlags;
  final int payloadSize;
  final String sessionId;
  final String country;
  final String isp;
  final String operatingSystem;
  final double riskScore;
  final String packetStatus;
  final String? attackType;
  final double? threatScore;
  final String? severity;
  final String? detectionRule;
  final String? threatDescription;
  final String? recommendedAction;
  final double? confidence;

  PacketModel({
    required this.packetId,
    required this.timestamp,
    required this.sourceIP,
    required this.destinationIP,
    required this.sourcePort,
    required this.destinationPort,
    required this.macAddress,
    required this.protocol,
    required this.applicationProtocol,
    required this.packetSize,
    required this.ttl,
    required this.windowSize,
    required this.sequenceNumber,
    required this.acknowledgementNumber,
    required this.tcpFlags,
    required this.payloadSize,
    required this.sessionId,
    required this.country,
    required this.isp,
    required this.operatingSystem,
    required this.riskScore,
    required this.packetStatus,
    this.attackType,
    this.threatScore,
    this.severity,
    this.detectionRule,
    this.threatDescription,
    this.recommendedAction,
    this.confidence,
  });

  Map<String, dynamic> toMap() {
    return {
      'packetId': packetId,
      'timestamp': timestamp.toIso8601String(),
      'sourceIP': sourceIP,
      'destinationIP': destinationIP,
      'sourcePort': sourcePort,
      'destinationPort': destinationPort,
      'macAddress': macAddress,
      'protocol': protocol,
      'applicationProtocol': applicationProtocol,
      'packetSize': packetSize,
      'ttl': ttl,
      'windowSize': windowSize,
      'sequenceNumber': sequenceNumber,
      'acknowledgementNumber': acknowledgementNumber,
      'tcpFlags': tcpFlags,
      'payloadSize': payloadSize,
      'sessionId': sessionId,
      'country': country,
      'isp': isp,
      'operatingSystem': operatingSystem,
      'riskScore': riskScore,
      'packetStatus': packetStatus,
      'attackType': attackType,
      'threatScore': threatScore,
      'severity': severity,
      'detectionRule': detectionRule,
      'threatDescription': threatDescription,
      'recommendedAction': recommendedAction,
      'confidence': confidence,
    };
  }

  factory PacketModel.fromMap(Map<String, dynamic> map) {
    return PacketModel(
      packetId: map['packetId'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      sourceIP: map['sourceIP'] as String,
      destinationIP: map['destinationIP'] as String,
      sourcePort: map['sourcePort'] as int,
      destinationPort: map['destinationPort'] as int,
      macAddress: map['macAddress'] as String,
      protocol: map['protocol'] as String,
      applicationProtocol: map['applicationProtocol'] as String,
      packetSize: map['packetSize'] as int,
      ttl: map['ttl'] as int,
      windowSize: map['windowSize'] as int,
      sequenceNumber: map['sequenceNumber'] as int,
      acknowledgementNumber: map['acknowledgementNumber'] as int,
      tcpFlags: map['tcpFlags'] as String,
      payloadSize: map['payloadSize'] as int,
      sessionId: map['sessionId'] as String,
      country: map['country'] as String,
      isp: map['isp'] as String,
      operatingSystem: map['operatingSystem'] as String,
      riskScore: (map['riskScore'] as num).toDouble(),
      packetStatus: map['packetStatus'] as String,
      attackType: map['attackType'] as String?,
      threatScore: map['threatScore'] != null ? (map['threatScore'] as num).toDouble() : null,
      severity: map['severity'] as String?,
      detectionRule: map['detectionRule'] as String?,
      threatDescription: map['threatDescription'] as String?,
      recommendedAction: map['recommendedAction'] as String?,
      confidence: map['confidence'] != null ? (map['confidence'] as num).toDouble() : null,
    );
  }

  PacketModel copyWith({
    String? packetId,
    DateTime? timestamp,
    String? sourceIP,
    String? destinationIP,
    int? sourcePort,
    int? destinationPort,
    String? macAddress,
    String? protocol,
    String? applicationProtocol,
    int? packetSize,
    int? ttl,
    int? windowSize,
    int? sequenceNumber,
    int? acknowledgementNumber,
    String? tcpFlags,
    int? payloadSize,
    String? sessionId,
    String? country,
    String? isp,
    String? operatingSystem,
    double? riskScore,
    String? packetStatus,
    String? attackType,
    double? threatScore,
    String? severity,
    String? detectionRule,
    String? threatDescription,
    String? recommendedAction,
    double? confidence,
  }) {
    return PacketModel(
      packetId: packetId ?? this.packetId,
      timestamp: timestamp ?? this.timestamp,
      sourceIP: sourceIP ?? this.sourceIP,
      destinationIP: destinationIP ?? this.destinationIP,
      sourcePort: sourcePort ?? this.sourcePort,
      destinationPort: destinationPort ?? this.destinationPort,
      macAddress: macAddress ?? this.macAddress,
      protocol: protocol ?? this.protocol,
      applicationProtocol: applicationProtocol ?? this.applicationProtocol,
      packetSize: packetSize ?? this.packetSize,
      ttl: ttl ?? this.ttl,
      windowSize: windowSize ?? this.windowSize,
      sequenceNumber: sequenceNumber ?? this.sequenceNumber,
      acknowledgementNumber: acknowledgementNumber ?? this.acknowledgementNumber,
      tcpFlags: tcpFlags ?? this.tcpFlags,
      payloadSize: payloadSize ?? this.payloadSize,
      sessionId: sessionId ?? this.sessionId,
      country: country ?? this.country,
      isp: isp ?? this.isp,
      operatingSystem: operatingSystem ?? this.operatingSystem,
      riskScore: riskScore ?? this.riskScore,
      packetStatus: packetStatus ?? this.packetStatus,
      attackType: attackType ?? this.attackType,
      threatScore: threatScore ?? this.threatScore,
      severity: severity ?? this.severity,
      detectionRule: detectionRule ?? this.detectionRule,
      threatDescription: threatDescription ?? this.threatDescription,
      recommendedAction: recommendedAction ?? this.recommendedAction,
      confidence: confidence ?? this.confidence,
    );
  }
}
