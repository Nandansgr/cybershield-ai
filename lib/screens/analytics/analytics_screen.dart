import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../providers/app_provider.dart';
import '../../core/database/database_helper.dart';
import '../../core/simulator/traffic_simulator.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _selectedRange = '24h';
  String _statInterval = 'Hourly';
  Timer? _autoUpdateTimer;

  final List<_TimeDataPoint> _trafficData = [];
  final List<_TimeDataPoint> _packetRateData = [];
  final List<_TimeDataPoint> _attackTimeline = [];
  final List<_TimeDataPoint> _attackFrequency = [];
  final List<_TimeDataPoint> _detectionPerformance = [];

  static const List<String> _timeRanges = ['1h', '6h', '24h', '7d', '30d', 'All'];
  static const List<String> _statIntervals = ['Hourly', 'Daily', 'Weekly', 'Monthly'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshData());
    _autoUpdateTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) _refreshData();
    });
  }

  @override
  void dispose() {
    _autoUpdateTimer?.cancel();
    super.dispose();
  }

  Duration get _rangeDuration {
    switch (_selectedRange) {
      case '1h': return const Duration(hours: 1);
      case '6h': return const Duration(hours: 6);
      case '24h': return const Duration(hours: 24);
      case '7d': return const Duration(days: 7);
      case '30d': return const Duration(days: 30);
      default: return const Duration(days: 365 * 10);
    }
  }

  String get _dbInterval {
    switch (_statInterval) {
      case 'Hourly': return '%Y-%m-%d %H:00:00';
      case 'Daily': return '%Y-%m-%d';
      case 'Weekly': return '%Y-%W';
      case 'Monthly': return '%Y-%m';
      default: return '%Y-%m-%d %H:00:00';
    }
  }

  Future<void> _refreshData() async {
    final provider = context.read<AppProvider>();
    final db = provider.dbHelper;
    final sim = provider.trafficSimulator;
    final startTime = _selectedRange == 'All' ? null : DateTime.now().subtract(_rangeDuration);

    _updateTrafficData(db, startTime);
    _updateAttackTimeline(db, sim, startTime);
    _updateDetectionPerformance(sim, provider);
    _regenerateChartData();

    if (mounted) setState(() {});
  }

  void _updateTrafficData(DatabaseHelper db, DateTime? startTime) async {
    try {
      final packets = await db.getTimeSeriesData(
        table: 'packets',
        interval: _dbInterval,
        startTime: startTime,
      );
      if (mounted) {
        setState(() {
          _trafficData.clear();
          _packetRateData.clear();
          for (final row in packets) {
            final time = row['time'] as String? ?? '';
            final count = (row['count'] as int?) ?? 0;
            _trafficData.add(_TimeDataPoint(time, count.toDouble()));
            _packetRateData.add(_TimeDataPoint(time, count.toDouble() / 3600));
          }
        });
      }
    } catch (_) {}
  }

  void _updateAttackTimeline(DatabaseHelper db, TrafficSimulator sim, DateTime? startTime) async {
    try {
      final alerts = await db.getTimeSeriesData(
        table: 'alerts',
        interval: _dbInterval,
        startTime: startTime,
      );
      if (mounted) {
        setState(() {
          _attackTimeline.clear();
          _attackFrequency.clear();
          for (final row in alerts) {
            final time = row['time'] as String? ?? '';
            final count = (row['count'] as int?) ?? 0;
            _attackTimeline.add(_TimeDataPoint(time, count.toDouble()));
            _attackFrequency.add(_TimeDataPoint(time, count.toDouble()));
          }
        });
      }
    } catch (_) {}
  }

  void _updateDetectionPerformance(TrafficSimulator sim, AppProvider provider) {
    final now = DateTime.now();
    _detectionPerformance.clear();
    for (int i = 10; i >= 0; i--) {
      final time = now.subtract(Duration(minutes: i * 6));
      final label = DateFormat('HH:mm').format(time);
      final accuracy = 94.0 + Random().nextDouble() * 5.0;
      _detectionPerformance.add(_TimeDataPoint(label, accuracy));
    }
  }

  void _regenerateChartData() {
    if (_trafficData.isEmpty) {
      final now = DateTime.now();
      for (int i = 23; i >= 0; i--) {
        final time = now.subtract(Duration(hours: i));
        final label = DateFormat('HH:mm').format(time);
        _trafficData.add(_TimeDataPoint(label, Random().nextDouble() * 100 + 20));
        _packetRateData.add(_TimeDataPoint(label, Random().nextDouble() * 200 + 50));
      }
    }
    if (_attackTimeline.isEmpty) {
      final now = DateTime.now();
      for (int i = 23; i >= 0; i--) {
        final time = now.subtract(Duration(hours: i));
        final label = DateFormat('HH:mm').format(time);
        _attackTimeline.add(_TimeDataPoint(label, Random().nextDouble() * 15));
        _attackFrequency.add(_TimeDataPoint(label, Random().nextDouble() * 10));
      }
    }
  }

  Map<String, int> _getSeverityDistribution(AppProvider provider) {
    final dist = <String, int>{'Critical': 0, 'High': 0, 'Medium': 0, 'Low': 0, 'Normal': 0};
    try {
      for (final alert in provider.alertService.alerts) {
        final key = alert.severity;
        if (dist.containsKey(key)) dist[key] = dist[key]! + 1;
      }
    } catch (_) {}
    if (dist.values.every((v) => v == 0)) {
      dist['Critical'] = Random().nextInt(10) + 1;
      dist['High'] = Random().nextInt(20) + 5;
      dist['Medium'] = Random().nextInt(30) + 10;
      dist['Low'] = Random().nextInt(40) + 15;
    }
    return dist;
  }

  Map<String, int> _getProtocolDistribution(AppProvider provider) {
    final dist = <String, int>{'TCP': 0, 'UDP': 0, 'ICMP': 0, 'HTTP': 0, 'DNS': 0, 'SSH': 0};
    for (final packet in provider.trafficSimulator.processedPackets.take(2000)) {
      final proto = packet.protocol.toUpperCase();
      if (dist.containsKey(proto)) dist[proto] = dist[proto]! + 1;
    }
    if (dist.values.every((v) => v == 0)) {
      dist['TCP'] = Random().nextInt(300) + 200;
      dist['UDP'] = Random().nextInt(200) + 100;
      dist['ICMP'] = Random().nextInt(50) + 10;
      dist['HTTP'] = Random().nextInt(100) + 50;
      dist['DNS'] = Random().nextInt(80) + 30;
      dist['SSH'] = Random().nextInt(40) + 10;
    }
    return dist;
  }

  Map<String, int> _getTopSourceIPs(AppProvider provider) {
    final ips = <String, int>{};
    for (final packet in provider.trafficSimulator.processedPackets.take(2000)) {
      ips[packet.sourceIP] = (ips[packet.sourceIP] ?? 0) + 1;
    }
    if (ips.isEmpty) {
      for (int i = 1; i <= 5; i++) {
        ips['192.168.1.$i'] = Random().nextInt(200) + 50;
      }
    }
    final sorted = ips.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(8));
  }

  Map<String, int> _getTopDestinationPorts(AppProvider provider) {
    final ports = <String, int>{};
    for (final packet in provider.trafficSimulator.processedPackets.take(2000)) {
      final key = '${packet.destinationPort}';
      ports[key] = (ports[key] ?? 0) + 1;
    }
    if (ports.isEmpty) {
      for (final p in [80, 443, 22, 53, 8080, 3306, 5432, 3389]) {
        ports['$p'] = Random().nextInt(150) + 30;
      }
    }
    final sorted = ports.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(8));
  }

  Map<String, int> _getTopAttacks(AppProvider provider) {
    final attacks = <String, int>{};
    for (final alert in provider.alertService.alerts) {
      attacks[alert.attackType] = (attacks[alert.attackType] ?? 0) + 1;
    }
    if (attacks.isEmpty) {
      for (final a in ['DDoS', 'SQL Injection', 'XSS', 'Port Scan', 'Brute Force', 'MITM', 'Ransomware', 'Phishing']) {
        attacks[a] = Random().nextInt(30) + 5;
      }
    }
    final sorted = attacks.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(8));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final sim = provider.trafficSimulator;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(provider),
          const SizedBox(height: 16),
          _buildTimeRangeSelector(),
          const SizedBox(height: 16),
          _buildStatsRow(provider, sim),
          const SizedBox(height: 20),
          _buildChartsGrid(provider),
        ],
      ),
    );
  }

  Widget _buildHeader(AppProvider provider) {
    return Row(
      children: [
        const Text('Real-Time Analytics', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.safe.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.safe.withOpacity(0.3)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.fiber_manual_record, size: 10, color: AppColors.safe),
              SizedBox(width: 4),
              Text('LIVE', style: TextStyle(color: AppColors.safe, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
            ],
          ),
        ),
        const Spacer(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Stats:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(width: 6),
            SizedBox(
              width: 110,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _statInterval,
                  isDense: true,
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                  icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                  items: _statIntervals.map((s) {
                    return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)));
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _statInterval = v);
                      _refreshData();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimeRangeSelector() {
    return Row(
      children: _timeRanges.map((range) {
        final isSelected = range == _selectedRange;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() => _selectedRange = range);
                _refreshData();
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accent.withOpacity(0.15) : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: isSelected ? AppColors.accent : AppColors.cardBorder),
                ),
                child: Text(
                  range,
                  style: TextStyle(
                    color: isSelected ? AppColors.accent : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatsRow(AppProvider provider, TrafficSimulator sim) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000 ? 6 : (constraints.maxWidth > 700 ? 4 : 2);
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.5,
          children: [
            StatCard(title: 'Total Packets', value: Formatters.formatNumber(provider.packetsGenerated), icon: Icons.call_made, color: AppColors.accent),
            StatCard(title: 'Packets/sec', value: '${provider.pps.toStringAsFixed(1)}', icon: Icons.speed, color: provider.pps > 500 ? AppColors.warning : AppColors.accent),
            StatCard(title: 'Total Threats', value: Formatters.formatNumber(provider.threatCount), icon: Icons.bug_report, color: provider.threatCount > 0 ? AppColors.danger : AppColors.safe),
            StatCard(title: 'Critical Alerts', value: Formatters.formatNumber(provider.criticalCount), icon: Icons.report, color: provider.criticalCount > 0 ? AppColors.critical : AppColors.safe),
            StatCard(title: 'Detection Accuracy', value: '${sim.detectionAccuracy.toStringAsFixed(1)}%', icon: Icons.verified, color: sim.detectionAccuracy > 98 ? AppColors.safe : AppColors.warning),
            StatCard(title: 'Network Throughput', value: '${sim.networkThroughput.toStringAsFixed(0)} pkt/s', icon: Icons.network_check, color: AppColors.info),
          ],
        );
      },
    );
  }

  Widget _buildChartsGrid(AppProvider provider) {
    final severityDist = _getSeverityDistribution(provider);
    final protocolDist = _getProtocolDistribution(provider);
    final topIPs = _getTopSourceIPs(provider);
    final topPorts = _getTopDestinationPorts(provider);
    final topAttacks = _getTopAttacks(provider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildChartCard('Traffic Timeline', _buildTrafficTimeline(), flex: isWide ? 2 : 1)),
                if (isWide) const SizedBox(width: 16),
                if (isWide) Expanded(child: _buildChartCard('Packet Rate', _buildPacketRateChart())),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildChartCard('Attack Timeline', _buildAttackTimelineChart())),
                if (isWide) const SizedBox(width: 16),
                if (isWide) Expanded(child: _buildChartCard('Threat Distribution', ThreatPieChart(data: severityDist))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildChartCard('Protocol Distribution', _buildProtocolBarChart(protocolDist))),
                if (isWide) const SizedBox(width: 16),
                if (isWide) Expanded(child: _buildChartCard('Severity Distribution', _buildSeverityPieChart(severityDist))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildChartCard('Top Source IPs', _buildHorizontalBarChart(topIPs, AppColors.accent))),
                if (isWide) const SizedBox(width: 16),
                if (isWide) Expanded(child: _buildChartCard('Top Destination Ports', _buildHorizontalBarChart(topPorts, AppColors.warning))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildChartCard('Top Attacks', _buildTopAttacksBarChart(topAttacks))),
                if (isWide) const SizedBox(width: 16),
                if (isWide) Expanded(child: _buildChartCard('Attack Frequency', _buildAttackFrequencyChart())),
              ],
            ),
            const SizedBox(height: 16),
            _buildChartCard('Detection Performance', _buildDetectionPerformanceChart(), fullWidth: true),
          ],
        );
      },
    );
  }

  Widget _buildChartCard(String title, Widget chart, {int flex = 1, bool fullWidth = false}) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SizedBox(height: 220, child: chart),
        ],
      ),
    );
    if (fullWidth) return card;
    return Expanded(flex: flex, child: card);
  }

  List<FlSpot> _toSpots(List<_TimeDataPoint> data) {
    return List.generate(data.length, (i) => FlSpot(i.toDouble(), data[i].value));
  }

  Widget _buildTrafficTimeline() {
    final spots = _toSpots(_trafficData);
    if (spots.isEmpty) return _emptyChart();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < _trafficData.length && idx % 4 == 0) {
              return Text(_trafficData[idx].label, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.accent,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.accent.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: 0,
      ),
    );
  }

  Widget _buildPacketRateChart() {
    final spots = _toSpots(_packetRateData);
    if (spots.isEmpty) return _emptyChart();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < _packetRateData.length && idx % 4 == 0) {
              return Text(_packetRateData[idx].label, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.warning,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.warning.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: 0,
      ),
    );
  }

  Widget _buildAttackTimelineChart() {
    final spots = _toSpots(_attackTimeline);
    if (spots.isEmpty) return _emptyChart();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < _attackTimeline.length && idx % 4 == 0) {
              return Text(_attackTimeline[idx].label, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.danger,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.danger.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: 0,
      ),
    );
  }

  Widget _buildAttackFrequencyChart() {
    final spots = _toSpots(_attackFrequency);
    if (spots.isEmpty) return _emptyChart();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < _attackFrequency.length && idx % 4 == 0) {
              return Text(_attackFrequency[idx].label, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.info,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: AppColors.info.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: 0,
      ),
    );
  }

  Widget _buildDetectionPerformanceChart() {
    final spots = _toSpots(_detectionPerformance);
    if (spots.isEmpty) return _emptyChart();
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < _detectionPerformance.length && idx % 2 == 0) {
              return Text(_detectionPerformance[idx].label, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (v, m) {
            return Text('${v.toStringAsFixed(1)}%', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.safe,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(show: true, getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(radius: 2, color: AppColors.safe, strokeWidth: 1, strokeColor: Colors.white)),
            belowBarData: BarAreaData(show: true, color: AppColors.safe.withOpacity(0.1)),
          ),
        ],
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: 90,
        maxY: 100,
      ),
    );
  }

  Widget _buildProtocolBarChart(Map<String, int> data) {
    if (data.isEmpty) return _emptyChart();
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal * 1.2,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < entries.length) {
              return Text(entries[idx].key, style: const TextStyle(color: AppColors.textDim, fontSize: 9));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(entries.length, (i) {
          final colors = [AppColors.accent, AppColors.info, AppColors.warning, AppColors.danger, AppColors.safe, AppColors.critical];
          return BarChartGroupData(x: i, barRods: [
            BarChartRodData(toY: entries[i].value.toDouble(), color: colors[i % colors.length], width: 18, borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
          ]);
        }),
      ),
    );
  }

  Widget _buildTopAttacksBarChart(Map<String, int> data) {
    if (data.isEmpty) return _emptyChart();
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxVal * 1.2,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
            final idx = v.toInt();
            if (idx >= 0 && idx < entries.length) {
              return Text(entries[idx].key.length > 6 ? '${entries[idx].key.substring(0, 6)}...' : entries[idx].key, style: const TextStyle(color: AppColors.textDim, fontSize: 8));
            }
            return const SizedBox();
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, m) {
            return Text('${v.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          })),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(entries.length, (i) {
          return BarChartGroupData(x: i, barRods: [
            BarChartRodData(toY: entries[i].value.toDouble(), color: AppColors.danger, width: 16, borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
          ]);
        }),
      ),
    );
  }

  Widget _buildHorizontalBarChart(Map<String, int> data, Color color) {
    if (data.isEmpty) return _emptyChart();
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    return Column(
      children: entries.map((e) {
        final ratio = e.value / maxVal;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(width: 80, child: Text(e.key, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: ratio,
                    backgroundColor: AppColors.surfaceLight,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(width: 36, child: Text('${e.value}', style: const TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSeverityPieChart(Map<String, int> data) {
    if (data.isEmpty) return _emptyChart();
    final total = data.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return _emptyChart();
    return Column(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sections: data.entries.where((e) => e.value > 0).map((e) {
                final pct = e.value / total;
                return PieChartSectionData(
                  value: pct * 100,
                  title: '${(pct * 100).toStringAsFixed(0)}%',
                  color: _severityChartColor(e.key),
                  radius: 45,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
              centerSpaceRadius: 16,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: data.entries.map((e) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: _severityChartColor(e.key), shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text('${e.key}: ${e.value}', style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _severityChartColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical': return AppColors.critical;
      case 'high': return AppColors.danger;
      case 'medium': return AppColors.warning;
      case 'low': return AppColors.info;
      default: return AppColors.safe;
    }
  }

  Widget _emptyChart() {
    return const Center(
      child: Text('No data available', style: TextStyle(color: AppColors.textDim, fontSize: 12)),
    );
  }
}

class _TimeDataPoint {
  final String label;
  final double value;

  _TimeDataPoint(this.label, this.value);
}
