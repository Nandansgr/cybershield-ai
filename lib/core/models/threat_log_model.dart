class ThreatLogModel {
  final String logId;
  final String packetId;
  final String attackType;
  final String severity;
  final String detectionRule;
  final DateTime timestamp;
  final String status;
  final String? actionTaken;
  final String? comment;

  ThreatLogModel({
    required this.logId,
    required this.packetId,
    required this.attackType,
    required this.severity,
    required this.detectionRule,
    required this.timestamp,
    required this.status,
    this.actionTaken,
    this.comment,
  });

  Map<String, dynamic> toMap() {
    return {
      'logId': logId,
      'packetId': packetId,
      'attackType': attackType,
      'severity': severity,
      'detectionRule': detectionRule,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'actionTaken': actionTaken,
      'comment': comment,
    };
  }

  factory ThreatLogModel.fromMap(Map<String, dynamic> map) {
    return ThreatLogModel(
      logId: map['logId'] as String,
      packetId: map['packetId'] as String,
      attackType: map['attackType'] as String,
      severity: map['severity'] as String,
      detectionRule: map['detectionRule'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      status: map['status'] as String,
      actionTaken: map['actionTaken'] as String?,
      comment: map['comment'] as String?,
    );
  }
}
