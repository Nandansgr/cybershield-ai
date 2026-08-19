import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class AttackSimulatorScreen extends StatefulWidget {
  const AttackSimulatorScreen({super.key});

  @override
  State<AttackSimulatorScreen> createState() => _AttackSimulatorScreenState();
}

class _AttackSimulatorScreenState extends State<AttackSimulatorScreen> {
  final List<String> _attackTypes = [
    'Normal Traffic', 'Port Scanning', 'TCP SYN Scan', 'TCP Connect Scan',
    'UDP Scan', 'XMAS Scan', 'FIN Scan', 'NULL Scan', 'Ping Sweep',
    'ARP Scan', 'Brute Force Login', 'SSH Brute Force', 'FTP Brute Force',
    'HTTP Login Brute Force', 'Password Spray', 'Credential Stuffing',
    'DDoS', 'TCP SYN Flood', 'UDP Flood', 'ICMP Flood', 'HTTP Flood',
    'Slowloris', 'DNS Amplification', 'Reflection Attack',
    'SQL Injection Traffic', 'Cross Site Scripting Traffic',
    'Command Injection', 'Directory Traversal', 'Remote File Inclusion',
    'DNS Tunneling', 'Malware Communication', 'Ransomware Beacon',
    'Trojan Traffic', 'Botnet Communication', 'Cryptomining Traffic',
    'Data Exfiltration', 'Suspicious DNS Requests', 'C2 Communication',
    'Mixed Attack Mode', 'Random Attack Mode', 'Continuous Simulation Mode',
  ];

  final List<Map<String, dynamic>> _durationOptions = [
    {'label': '30s', 'value': 30},
    {'label': '60s', 'value': 60},
    {'label': '120s', 'value': 120},
    {'label': '300s', 'value': 300},
    {'label': '600s', 'value': 600},
    {'label': 'Continuous', 'value': -1},
  ];

  String _selectedAttackType = 'Normal Traffic';
  double _intensity = 50;
  int _selectedDuration = 60;
  bool _continuousMode = false;
  final TextEditingController _targetIPController = TextEditingController(text: '192.168.1.100');
  final TextEditingController _sourceRangeController = TextEditingController(text: '10.0.0.0/24');
  double _packetRate = 100;
  bool _isSimulating = false;
  bool _isPaused = false;

  int _packetsSent = 0;
  int _attacksLaunched = 0;
  int _threatsDetected = 0;
  final List<Map<String, dynamic>> _recentAttacks = [];
  final List<FlSpot> _intensitySpots = [];
  int _timeCounter = 0;
  Timer? _intensityTimer;
  Timer? _durationTimer;
  int _elapsedSeconds = 0;
  final Random _random = Random();
  final ScrollController _logScrollController = ScrollController();
  Timer? _attackLogTimer;

  @override
  void initState() {
    super.initState();
    _startIntensityVisualization();
    _startAttackLogGenerator();
  }

  @override
  void dispose() {
    _targetIPController.dispose();
    _sourceRangeController.dispose();
    _intensityTimer?.cancel();
    _durationTimer?.cancel();
    _attackLogTimer?.cancel();
    _logScrollController.dispose();
    super.dispose();
  }

  void _startIntensityVisualization() {
    _intensityTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isSimulating) return;
      setState(() {
        _timeCounter++;
        final baseValue = _isPaused ? _intensity : (_intensity + _random.nextDouble() * 20 - 10.0);
        final value = baseValue.clamp(0.0, 100.0).toDouble();
        _intensitySpots.add(FlSpot(_timeCounter.toDouble(), value));
        if (_intensitySpots.length > 60) {
          _intensitySpots.removeAt(0);
        }
      });
    });
  }

  void _startAttackLogGenerator() {
    _attackLogTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_isSimulating || _isPaused) return;
      setState(() {
        final attackTypes = _selectedAttackType == 'Mixed Attack Mode'
            ? _attackTypes.where((t) => t != 'Normal Traffic' && t != 'Mixed Attack Mode' && t != 'Random Attack Mode' && t != 'Continuous Simulation Mode').toList()
            : [_selectedAttackType];
        final type = _selectedAttackType == 'Random Attack Mode'
            ? _attackTypes[_random.nextInt(_attackTypes.length)]
            : attackTypes[_random.nextInt(attackTypes.length)];

        _attacksLaunched++;
        _packetsSent += 50 + _random.nextInt(200);

        if (_random.nextDouble() < 0.35) {
          _threatsDetected++;
        }

        _recentAttacks.insert(0, {
          'time': DateTime.now(),
          'type': type,
          'intensity': _intensity.toInt(),
          'packets': 50 + _random.nextInt(200),
          'threatDetected': _random.nextDouble() < 0.35,
        });

        if (_recentAttacks.length > 100) {
          _recentAttacks.removeLast();
        }
      });
    });
  }

  void _startSimulation() {
    final appProvider = context.read<AppProvider>();
    setState(() {
      _isSimulating = true;
      _isPaused = false;
      _elapsedSeconds = 0;
      _continuousMode = _selectedDuration == -1;
    });

    appProvider.startSimulation(
      attackType: _selectedAttackType,
      intensity: _intensity.toInt(),
      packetRate: _packetRate.toInt(),
    );

    if (!_continuousMode) {
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _elapsedSeconds++;
        });
        if (_elapsedSeconds >= _selectedDuration) {
          _stopSimulation();
          timer.cancel();
        }
      });
    }
  }

  void _stopSimulation() {
    final appProvider = context.read<AppProvider>();
    appProvider.stopSimulation();
    _durationTimer?.cancel();
    setState(() {
      _isSimulating = false;
      _isPaused = false;
      _elapsedSeconds = 0;
    });
  }

  void _pauseSimulation() {
    final appProvider = context.read<AppProvider>();
    setState(() {
      _isPaused = !_isPaused;
    });
    if (_isPaused) {
      appProvider.pauseSimulation();
    } else {
      appProvider.startSimulation(
        attackType: _selectedAttackType,
        intensity: _intensity.toInt(),
        packetRate: _packetRate.toInt(),
      );
    }
  }

  void _resetStats() {
    setState(() {
      _packetsSent = 0;
      _attacksLaunched = 0;
      _threatsDetected = 0;
      _recentAttacks.clear();
      _intensitySpots.clear();
      _timeCounter = 0;
    });
  }

  String _formatDuration(int seconds) {
    if (_continuousMode) return 'Continuous';
    final d = Duration(seconds: seconds);
    return Formatters.formatDuration(d);
  }

  Color _getStatusColor() {
    if (!_isSimulating) return AppColors.textDim;
    if (_isPaused) return AppColors.warning;
    if (_selectedAttackType == 'Normal Traffic') return AppColors.safe;
    return AppColors.danger;
  }

  String _getStatusText() {
    if (!_isSimulating) return 'Idle';
    if (_isPaused) return 'Paused';
    return 'Running - $_selectedAttackType';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Attack Simulator'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _resetStats,
                tooltip: 'Reset Statistics',
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusCard(),
                const SizedBox(height: 16),
                _buildControlPanel(),
                const SizedBox(height: 16),
                _buildStatisticsRow(),
                const SizedBox(height: 16),
                _buildIntensityChart(),
                const SizedBox(height: 16),
                _buildRecentAttacksLog(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _getStatusColor().withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              !_isSimulating ? Icons.stop_circle_outlined : (_isPaused ? Icons.pause_circle_outline : Icons.play_circle_filled),
              color: _getStatusColor(),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getStatusText(), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: _getStatusColor())),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StatusIndicator(
                      active: _isSimulating && !_isPaused,
                      label: _isSimulating ? (_isPaused ? 'Paused' : 'Active') : 'Inactive',
                      activeColor: _getStatusColor(),
                    ),
                    if (_isSimulating) ...[
                      const SizedBox(width: 16),
                      Text(
                        'Elapsed: ${_formatDuration(_elapsedSeconds)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (!_continuousMode) ...[
                        const SizedBox(width: 8),
                        Text(
                          '/ ${_formatDuration(_selectedDuration)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textDim),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (_isSimulating && !_continuousMode) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${((_elapsedSeconds / _selectedDuration) * 100).toInt()}%',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlPanel() {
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
          const SectionHeader(title: 'Simulation Controls'),
          const SizedBox(height: 8),
          _buildDropdownField(
            label: 'Attack Type',
            value: _selectedAttackType,
            items: _attackTypes,
            onChanged: (val) => setState(() => _selectedAttackType = val),
            icon: Icons.security,
          ),
          const SizedBox(height: 16),
          _buildSliderField(
            label: 'Intensity',
            value: _intensity,
            min: 1,
            max: 100,
            divisions: 99,
            displayValue: '${_intensity.toInt()}%',
            icon: Icons.trending_up,
            onChanged: (val) => setState(() => _intensity = val),
          ),
          const SizedBox(height: 16),
          _buildDurationSelector(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  label: 'Target IP',
                  controller: _targetIPController,
                  icon: Icons.my_location,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  label: 'Source IP Range',
                  controller: _sourceRangeController,
                  icon: Icons.lan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSliderField(
            label: 'Packet Rate',
            value: _packetRate,
            min: 10,
            max: 1000,
            divisions: 99,
            displayValue: '${_packetRate.toInt()}/s',
            icon: Icons.speed,
            onChanged: (val) => setState(() => _packetRate = val),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    icon: Icon(_isSimulating ? (_isPaused ? Icons.play_arrow : Icons.pause) : Icons.play_arrow),
                    label: Text(_isSimulating ? (_isPaused ? 'Resume' : 'Pause') : 'Start Simulation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isSimulating ? (_isPaused ? AppColors.warning : AppColors.accent) : AppColors.safe,
                    ),
                    onPressed: _isSimulating ? _pauseSimulation : _startSimulation,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  onPressed: _isSimulating ? _stopSimulation : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: value,
                    isExpanded: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    items: items.map((item) {
                      return DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) onChanged(val);
                    },
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down, color: AppColors.textDim),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliderField({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String displayValue,
    required IconData icon,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.accent),
            const SizedBox(width: 8),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(displayValue, style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: AppColors.accent,
          inactiveColor: AppColors.cardBorder,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDurationSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.timer, size: 16, color: AppColors.accent),
            const SizedBox(width: 8),
            Text('Duration', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _durationOptions.map((option) {
              final value = option['value'] as int;
              final isSelected = value == _selectedDuration;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(option['label'] as String, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.accent : AppColors.textSecondary)),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedDuration = value;
                      _continuousMode = value == -1;
                    });
                  },
                  selectedColor: AppColors.accent.withOpacity(0.15),
                  side: BorderSide(color: isSelected ? AppColors.accent : AppColors.cardBorder),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 18, color: AppColors.accent),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticsRow() {
    return Row(
      children: [
        Expanded(child: StatCard(
          title: 'Packets Sent',
          value: Formatters.formatNumber(_packetsSent),
          icon: Icons.send,
          color: AppColors.info,
        )),
        const SizedBox(width: 10),
        Expanded(child: StatCard(
          title: 'Attacks Launched',
          value: Formatters.formatNumber(_attacksLaunched),
          icon: Icons.warning,
          color: AppColors.warning,
        )),
        const SizedBox(width: 10),
        Expanded(child: StatCard(
          title: 'Threats Detected',
          value: Formatters.formatNumber(_threatsDetected),
          icon: Icons.shield,
          color: _threatsDetected > 0 ? AppColors.danger : AppColors.safe,
        )),
      ],
    );
  }

  Widget _buildIntensityChart() {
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
              const Icon(Icons.show_chart, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Attack Intensity Over Time', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Text(
                'Last 60s',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: _intensitySpots.isEmpty
                ? const EmptyState(icon: Icons.show_chart, title: 'No Data', subtitle: 'Start simulation to see intensity')
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (value) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            getTitlesWidget: (value, meta) {
                              return Text('${value.toInt()}', style: const TextStyle(color: AppColors.textDim, fontSize: 10));
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            interval: 15,
                            getTitlesWidget: (value, meta) {
                              return Text('${value.toInt()}s', style: const TextStyle(color: AppColors.textDim, fontSize: 10));
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: _intensitySpots,
                          isCurved: true,
                          color: AppColors.danger,
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.danger.withOpacity(0.1),
                            spotsLine: const BarAreaSpotsLine(show: false),
                          ),
                        ),
                      ],
                      minX: _intensitySpots.isNotEmpty ? _intensitySpots.first.x : 0,
                      maxX: _intensitySpots.isNotEmpty ? _intensitySpots.last.x : 60,
                      minY: 0,
                      maxY: 100,
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (spots) => spots.map((spot) {
                            return LineTooltipItem(
                              '${spot.y.toInt()}%',
                              const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentAttacksLog() {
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
              const Icon(Icons.list_alt, size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text('Recent Attacks', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              Text('${_recentAttacks.length} entries', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentAttacks.isEmpty)
            const SizedBox(
              height: 120,
              child: EmptyState(icon: Icons.inbox, title: 'No Attacks', subtitle: 'Start simulation to see attack logs'),
            )
          else
            SizedBox(
              height: 300,
              child: ListView.separated(
                controller: _logScrollController,
                itemCount: _recentAttacks.length,
                separatorBuilder: (_, __) => const Divider(color: AppColors.dividerColor, height: 1),
                itemBuilder: (context, index) {
                  final attack = _recentAttacks[index];
                  final time = attack['time'] as DateTime;
                  final type = attack['type'] as String;
                  final intensity = attack['intensity'] as int;
                  final packets = attack['packets'] as int;
                  final threatDetected = attack['threatDetected'] as bool;

                  final isNormal = type == 'Normal Traffic';
                  final color = threatDetected
                      ? AppColors.danger
                      : (isNormal ? AppColors.safe : AppColors.warning);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            threatDetected ? Icons.shield : (isNormal ? Icons.check_circle : Icons.warning_amber),
                            color: color,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(type, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 2),
                              Text(
                                '${Formatters.formatTime(time)}  |  ${Formatters.formatNumber(packets)} packets  |  Intensity: $intensity%',
                                style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        if (threatDetected)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('THREAT', style: TextStyle(color: AppColors.danger, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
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
}
