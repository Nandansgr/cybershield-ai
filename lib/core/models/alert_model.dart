class AlertModel {
  final String alertId;
  final String packetId;
  final String attackType;
  final String severity;
  final String detectionRule;
  final DateTime timestamp;
  final String description;
  final String recommendedAction;
  final double threatScore;
  final double confidence;
  final String sourceIP;
  final String destinationIP;
  final String protocol;
  final int sourcePort;
  final int destinationPort;
  bool acknowledged;
  String? comment;

  AlertModel({
    required this.alertId,
    required this.packetId,
    required this.attackType,
    required this.severity,
    required this.detectionRule,
    required this.timestamp,
    required this.description,
    required this.recommendedAction,
    required this.threatScore,
    required this.confidence,
    required this.sourceIP,
    required this.destinationIP,
    required this.protocol,
    required this.sourcePort,
    required this.destinationPort,
    this.acknowledged = false,
    this.comment,
  });

  Map<String, dynamic> toMap() {
    return {
      'alertId': alertId,
      'packetId': packetId,
      'attackType': attackType,
      'severity': severity,
      'detectionRule': detectionRule,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
      'recommendedAction': recommendedAction,
      'threatScore': threatScore,
      'confidence': confidence,
      'sourceIP': sourceIP,
      'destinationIP': destinationIP,
      'protocol': protocol,
      'sourcePort': sourcePort,
      'destinationPort': destinationPort,
      'acknowledged': acknowledged ? 1 : 0,
      'comment': comment,
    };
  }

  factory AlertModel.fromMap(Map<String, dynamic> map) {
    return AlertModel(
      alertId: map['alertId'] as String,
      packetId: map['packetId'] as String,
      attackType: map['attackType'] as String,
      severity: map['severity'] as String,
      detectionRule: map['detectionRule'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      description: map['description'] as String,
      recommendedAction: map['recommendedAction'] as String,
      threatScore: (map['threatScore'] as num).toDouble(),
      confidence: (map['confidence'] as num).toDouble(),
      sourceIP: map['sourceIP'] as String,
      destinationIP: map['destinationIP'] as String,
      protocol: map['protocol'] as String,
      sourcePort: map['sourcePort'] as int,
      destinationPort: map['destinationPort'] as int,
      acknowledged: (map['acknowledged'] as int) == 1,
      comment: map['comment'] as String?,
    );
  }
}
