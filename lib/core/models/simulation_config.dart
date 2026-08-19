class SimulationConfig {
  String attackType;
  int intensity;
  int durationSeconds;
  String targetIP;
  String sourceIPRange;
  int packetRate;
  bool continuousMode;

  SimulationConfig({
    this.attackType = 'Normal Traffic',
    this.intensity = 50,
    this.durationSeconds = 60,
    this.targetIP = '192.168.1.100',
    this.sourceIPRange = '10.0.0.0/24',
    this.packetRate = 100,
    this.continuousMode = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'attackType': attackType,
      'intensity': intensity,
      'durationSeconds': durationSeconds,
      'targetIP': targetIP,
      'sourceIPRange': sourceIPRange,
      'packetRate': packetRate,
      'continuousMode': continuousMode ? 1 : 0,
    };
  }

  factory SimulationConfig.fromMap(Map<String, dynamic> map) {
    return SimulationConfig(
      attackType: map['attackType'] as String,
      intensity: map['intensity'] as int,
      durationSeconds: map['durationSeconds'] as int,
      targetIP: map['targetIP'] as String,
      sourceIPRange: map['sourceIPRange'] as String,
      packetRate: map['packetRate'] as int,
      continuousMode: (map['continuousMode'] as int) == 1,
    );
  }

  SimulationConfig copyWith({
    String? attackType,
    int? intensity,
    int? durationSeconds,
    String? targetIP,
    String? sourceIPRange,
    int? packetRate,
    bool? continuousMode,
  }) {
    return SimulationConfig(
      attackType: attackType ?? this.attackType,
      intensity: intensity ?? this.intensity,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      targetIP: targetIP ?? this.targetIP,
      sourceIPRange: sourceIPRange ?? this.sourceIPRange,
      packetRate: packetRate ?? this.packetRate,
      continuousMode: continuousMode ?? this.continuousMode,
    );
  }
}
