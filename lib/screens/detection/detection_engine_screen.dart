import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class DetectionEngineScreen extends StatefulWidget {
  const DetectionEngineScreen({super.key});

  @override
  State<DetectionEngineScreen> createState() => _DetectionEngineScreenState();
}

class _DetectionEngineScreenState extends State<DetectionEngineScreen> {
  bool _useAI = false;
  double _confidenceThreshold = 0.5;
  String _severityFilter = 'All';
  List<String> _activeRules = [];
  final List<Map<String, dynamic>> _detectionHistory = [];
  final List<Map<String, dynamic>> _realTimeFeed = [];
  Timer? _detectionTimer;
  Timer? _feedTimer;
  final Random _random = Random();
  final ScrollController _feedScrollController = ScrollController();

  int _totalDetections = 0;
  int _correctDetections = 0;
  int _falsePositives = 0;
  double _avgDetectionTime = 0;
  int _packetsAnalyzed = 0;
  int _totalResponseTime = 0;

  final List<Map<String, dynamic>> _rules = [
    {'name': 'Port Scan Detection', 'enabled': true, 'description': 'Detects port scanning activity', 'severity': 'Medium'},
    {'name': 'Brute Force Detection', 'enabled': true, 'description': 'Detects brute force login attempts', 'severity': 'High'},
    {'name': 'DDoS Detection', 'enabled': true, 'description': 'Detects DDoS attack patterns', 'severity': 'Critical'},
    {'name': 'Malware C2 Detection', 'enabled': true, 'description': 'Detects malware C2 communication', 'severity': 'Critical'},
    {'name': 'DNS Abuse Detection', 'enabled': true, 'description': 'Detects DNS tunneling and abuse', 'severity': 'High'},
    {'name': 'Data Exfiltration Detection', 'enabled': true, 'description': 'Detects data exfiltration attempts', 'severity': 'Critical'},
    {'name': 'Suspicious Port Detection', 'enabled': true, 'description': 'Detects suspicious port usage', 'severity': 'Medium'},
    {'name': 'Large Payload Detection', 'enabled': true, 'description': 'Detects unusually large payloads', 'severity': 'Medium'},
    {'name': 'Beaconing Detection', 'enabled': true, 'description': 'Detects C2 beaconing patterns', 'severity': 'High'},
    {'name': 'Lateral Movement Detection', 'enabled': true, 'description': 'Detects lateral movement', 'severity': 'High'},
    {'name': 'Blacklisted IP Detection', 'enabled': true, 'description': 'Detects blacklisted IP traffic', 'severity': 'Critical'},
    {'name': 'Repeated Connection Detection', 'enabled': true, 'description': 'Detects excessive reconnections', 'severity': 'Medium'},
  ];

  final List<String> _severityOptions = ['All', 'Low', 'Medium', 'High', 'Critical'];

  @override
  void initState() {
    super.initState();
    _activeRules = _rules.where((r) => r['enabled'] as bool).map((r) => r['name'] as String).toList();
    _startDetectionSimulation();
    _startFeedSimulation();
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _feedTimer?.cancel();
    _feedScrollController.dispose();
    super.dispose();
  }

  void _startDetectionSimulation() {
    _detectionTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final isThreat = _random.nextDouble() < 0.3;
      final detectionTime = 5 + _random.nextDouble() * 95;
      _totalResponseTime += detectionTime.toInt();
      _packetsAnalyzed += 100 + _random.nextInt(900);

      if (isThreat) {
        _totalDetections++;
        if (_random.nextDouble() < 0.82) {
          _correctDetections++;
        } else {
          _falsePositives++;
        }
      }

      final severityRoll = _random.nextDouble();
      final severity = severityRoll < 0.4 ? 'Low' : (severityRoll < 0.7 ? 'Medium' : (severityRoll < 0.9 ? 'High' : 'Critical'));
      final attackTypes = ['Port Scanning', 'Brute Force', 'DDoS', 'Malware C2', 'DNS Abuse', 'Data Exfiltration', 'Suspicious Activity', 'Beaconing', 'Lateral Movement', 'SQL Injection', 'XSS'];

      if (isThreat && (_severityFilter == 'All' || severity == _severityFilter)) {
        _detectionHistory.insert(0, {
          'id': 'DET-${DateTime.now().millisecondsSinceEpoch}',
          'timestamp': DateTime.now(),
          'type': attackTypes[_random.nextInt(attackTypes.length)],
          'severity': severity,
          'confidence': 0.6 + _random.nextDouble() * 0.39,
          'source': '${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}',
          'destination': '${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}',
          'rule': _rules[_random.nextInt(_rules.length)]['name'] as String,
          'responseTime': detectionTime,
        });

        if (_detectionHistory.length > 200) {
          _detectionHistory.removeLast();
        }
      }

      _avgDetectionTime = _totalDetections > 0
          ? _totalResponseTime / (_totalDetections)
          : 0;

      if (mounted) setState(() {});
    });
  }

  void _startFeedSimulation() {
    _feedTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      final isThreat = _random.nextDouble() < 0.25;
      final attackTypes = ['Port Scanning', 'Brute Force', 'DDoS', 'Malware C2', 'DNS Abuse', 'Data Exfiltration', 'Suspicious Activity', 'Beaconing', 'Lateral Movement', 'SQL Injection', 'XSS'];

      final severityRoll = _random.nextDouble();
      final severity = severityRoll < 0.4 ? 'Low' : (severityRoll < 0.7 ? 'Medium' : (severityRoll < 0.9 ? 'High' : 'Critical'));

      _realTimeFeed.insert(0, {
        'id': '${DateTime.now().millisecondsSinceEpoch}',
        'timestamp': DateTime.now(),
        'packetId': 'PKT-${_uuid()}',
        'type': isThreat ? attackTypes[_random.nextInt(attackTypes.length)] : 'Normal Traffic',
        'status': isThreat ? 'Malicious' : 'Benign',
        'severity': isThreat ? severity : 'None',
        'confidence': isThreat ? 0.6 + _random.nextDouble() * 0.39 : _random.nextDouble() * 0.3,
        'source': '${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}',
        'destination': '${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}.${_random.nextInt(256)}',
        'protocol': ['TCP', 'UDP', 'HTTP', 'HTTPS', 'DNS', 'ICMP', 'SSH', 'FTP'][_random.nextInt(8)],
        'size': 40 + _random.nextInt(1500),
      });

      if (_realTimeFeed.length > 100) {
        _realTimeFeed.removeLast();
      }

      if (mounted) setState(() {});
    });
  }

  String _uuid() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return '${now.toRadixString(16)}-${_random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  void _toggleRule(int index) {
    setState(() {
      _rules[index]['enabled'] = !(_rules[index]['enabled'] as bool);
      _activeRules = _rules.where((r) => r['enabled'] as bool).map((r) => r['name'] as String).toList();
    });
  }

  void _toggleDetectionMode() {
    setState(() {
      _useAI = !_useAI;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final engine = appProvider.detectionEngine;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detection Engine'),
            actions: [
              _buildModeToggle(context),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatsRow(engine),
                const SizedBox(height: 16),
                _buildControlsSection(),
                const SizedBox(height: 16),
                _buildActiveRulesSection(),
                const SizedBox(height: 16),
                _buildDetectionHistoryTable(),
                const SizedBox(height: 16),
                _buildRealTimeFeed(),
                const SizedBox(height: 16),
                _buildPerformanceMetrics(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeToggle(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Rules', style: Theme.of(context).textTheme.bodySmall),
          Switch(
            value: _useAI,
            onChanged: (_) => _toggleDetectionMode(),
            activeColor: AppColors.accent,
            inactiveTrackColor: AppColors.cardBorder,
          ),
          Text('AI', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: _useAI ? AppColors.accent : AppColors.textDim)),
        ],
      ),
    );
  }

  Widget _buildStatsRow(dynamic engine) {
    final accuracy = _totalDetections > 0 ? (_correctDetections / _totalDetections) * 100 : 100.0;

    return Row(
      children: [
        Expanded(child: StatCard(
          title: 'Total Detections',
          value: Formatters.formatNumber(_totalDetections),
          icon: Icons.warning_amber,
          color: AppColors.danger,
        )),
        const SizedBox(width: 10),
        Expanded(child: StatCard(
          title: 'Accuracy',
          value: '${accuracy.toStringAsFixed(1)}%',
          icon: Icons.check_circle,
          color: accuracy > 90 ? AppColors.safe : (accuracy > 75 ? AppColors.warning : AppColors.danger),
        )),
        const SizedBox(width: 10),
        Expanded(child: StatCard(
          title: 'False Positives',
          value: Formatters.formatNumber(_falsePositives),
          icon: Icons.cancel,
          color: _falsePositives > 50 ? AppColors.danger : AppColors.warning,
        )),
      ],
    );
  }

  Widget _buildControlsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Detection Controls'),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.confirmation_number, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Confidence Threshold', style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('${(_confidenceThreshold * 100).toInt()}%', style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          Slider(
            value: _confidenceThreshold,
            min: 0.0,
            max: 1.0,
            divisions: 100,
            activeColor: AppColors.accent,
            inactiveColor: AppColors.cardBorder,
            onChanged: (val) => setState(() => _confidenceThreshold = val),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.filter_alt, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Severity Filter', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(width: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _severityOptions.map((option) {
                      final isSelected = option == _severityFilter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(option, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.accent : AppColors.textSecondary)),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _severityFilter = option),
                          selectedColor: AppColors.accent.withOpacity(0.15),
                          checkmarkColor: AppColors.accent,
                          side: BorderSide(color: isSelected ? AppColors.accent : AppColors.cardBorder),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRulesSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rule, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Active Rules', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${_activeRules.length}/${_rules.length} active', style: const TextStyle(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._rules.map((rule) {
            final index = _rules.indexOf(rule);
            final enabled = rule['enabled'] as bool;
            final name = rule['name'] as String;
            final description = rule['description'] as String;
            final severity = rule['severity'] as String;

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: enabled ? AppColors.surfaceLight : AppColors.surfaceLight.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: enabled ? AppColors.cardBorder : AppColors.cardBorder.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    SeverityBadge(severity: severity, fontSize: 10),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: TextStyle(color: enabled ? AppColors.textPrimary : AppColors.textDim, fontSize: 13, fontWeight: FontWeight.w500)),
                          Text(description, style: TextStyle(color: enabled ? AppColors.textSecondary : AppColors.textDim, fontSize: 11)),
                        ],
                      ),
                    ),
                    Switch(
                      value: enabled,
                      onChanged: (_) => _toggleRule(index),
                      activeColor: AppColors.accent,
                      inactiveTrackColor: AppColors.cardBorder,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDetectionHistoryTable() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Detection History', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Text('${_detectionHistory.length} entries', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          if (_detectionHistory.isEmpty)
            const SizedBox(
              height: 100,
              child: EmptyState(icon: Icons.history, title: 'No Detections', subtitle: 'Detection history will appear here'),
            )
          else
            SizedBox(
              height: 280,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AppColors.surfaceLight),
                  dataRowColor: WidgetStateProperty.all(Colors.transparent),
                  headingTextStyle: const TextStyle(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.w600),
                  dataTextStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                  columnSpacing: 20,
                  columns: const [
                    DataColumn(label: Text('ID')),
                    DataColumn(label: Text('Time')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Severity')),
                    DataColumn(label: Text('Confidence')),
                    DataColumn(label: Text('Source')),
                    DataColumn(label: Text('Rule')),
                  ],
                  rows: _detectionHistory.take(50).map((detection) {
                    final severity = detection['severity'] as String;
                    final confidence = (detection['confidence'] as double) * 100;
                    return DataRow(cells: [
                      DataCell(Text(detection['id'] as String, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary))),
                      DataCell(Text(Formatters.formatTime(detection['timestamp'] as DateTime), style: const TextStyle(fontSize: 11))),
                      DataCell(Text(detection['type'] as String, style: const TextStyle(fontSize: 11))),
                      DataCell(SeverityBadge(severity: severity, fontSize: 10)),
                      DataCell(Text('${confidence.toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: AppColors.accent))),
                      DataCell(Text(detection['source'] as String, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
                      DataCell(Text(detection['rule'] as String, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary))),
                    ]);
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRealTimeFeed() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.stream, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Real-Time Detection Feed', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              StatusIndicator(
                active: true,
                label: 'LIVE',
                activeColor: AppColors.danger,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_realTimeFeed.isEmpty)
            const SizedBox(
              height: 100,
              child: EmptyState(icon: Icons.hourglass_empty, title: 'Waiting for Data', subtitle: 'Real-time feed will populate automatically'),
            )
          else
            SizedBox(
              height: 300,
              child: ListView.separated(
                controller: _feedScrollController,
                itemCount: _realTimeFeed.length,
                separatorBuilder: (_, __) => const Divider(color: AppColors.dividerColor, height: 1),
                itemBuilder: (context, index) {
                  final item = _realTimeFeed[index];
                  final timestamp = item['timestamp'] as DateTime;
                  final type = item['type'] as String;
                  final status = item['status'] as String;
                  final severity = item['severity'] as String;
                  final confidence = item['confidence'] as double;
                  final source = item['source'] as String;
                  final destination = item['destination'] as String;
                  final protocol = item['protocol'] as String;
                  final size = item['size'] as int;

                  final isMalicious = status == 'Malicious';
                  final color = isMalicious ? AppColors.danger : AppColors.safe;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                            boxShadow: isMalicious ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 4, spreadRadius: 1)] : [],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(type, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isMalicious ? AppColors.danger : AppColors.textPrimary)),
                                  const SizedBox(width: 8),
                                  if (isMalicious) SeverityBadge(severity: severity, fontSize: 9),
                                  const Spacer(),
                                  Text(Formatters.formatTime(timestamp), style: const TextStyle(color: AppColors.textDim, fontSize: 10)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$protocol  |  $source → $destination  |  ${Formatters.formatBytes(size)}  |  ${(confidence * 100).toStringAsFixed(0)}% confidence',
                                style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Performance Metrics'),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.timer, size: 16, color: AppColors.info),
                          const SizedBox(width: 8),
                          Text('Avg Detection Time', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${_avgDetectionTime.toStringAsFixed(1)} ms', style: const TextStyle(color: AppColors.info, fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.analytics, size: 16, color: AppColors.accent),
                          const SizedBox(width: 8),
                          Text('Packets Analyzed', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(Formatters.formatNumber(_packetsAnalyzed), style: const TextStyle(color: AppColors.accent, fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
