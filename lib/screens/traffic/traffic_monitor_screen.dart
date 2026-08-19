import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../core/models/packet_model.dart';
import '../../core/simulator/traffic_simulator.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class TrafficMonitorScreen extends StatefulWidget {
  const TrafficMonitorScreen({super.key});

  @override
  State<TrafficMonitorScreen> createState() => _TrafficMonitorScreenState();
}

class _TrafficMonitorScreenState extends State<TrafficMonitorScreen> {
  static const double _tableWidth = 1080.0;
  final List<PacketModel> _allPackets = [];
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _tableScrollController = ScrollController();
  StreamSubscription<PacketModel>? _subscription;

  String _searchQuery = '';
  String _statusFilter = 'All';
  String _protocolFilter = 'All';
  bool _autoScroll = true;
  int _currentPage = 0;
  int _pageSize = 50;
  TrafficPattern _selectedPattern = TrafficPattern.idle;
  bool _isRunning = false;
  bool _isPaused = false;

  static const List<String> _statusOptions = ['All', 'Normal', 'Suspicious', 'Malicious'];
  static const List<String> _protocolOptions = ['All', 'TCP', 'UDP', 'ICMP', 'HTTP', 'HTTPS', 'DNS', 'SSH'];

  static const Map<TrafficPattern, String> _patternLabels = {
    TrafficPattern.idle: 'Idle',
    TrafficPattern.office: 'Office',
    TrafficPattern.webBrowsing: 'Web Browsing',
    TrafficPattern.videoStreaming: 'Video Streaming',
    TrafficPattern.gaming: 'Gaming',
    TrafficPattern.fileTransfers: 'File Transfers',
    TrafficPattern.cloudApplications: 'Cloud Applications',
    TrafficPattern.email: 'Email',
    TrafficPattern.ioTDevices: 'IoT Devices',
    TrafficPattern.vpn: 'VPN',
    TrafficPattern.attack: 'Attack',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  void _initialize() {
    final sim = context.read<AppProvider>().trafficSimulator;
    _isRunning = sim.isRunning;
    _isPaused = sim.isPaused;
    _selectedPattern = sim.currentPattern;
    final existing = sim.getRecentPackets(500);
    if (existing.isNotEmpty) {
      setState(() => _allPackets.addAll(existing.reversed));
    }
    _subscription = sim.packetStream.listen((packet) {
      if (mounted) {
        setState(() {
          _allPackets.insert(0, packet);
          if (_allPackets.length > 5000) {
            _allPackets.removeRange(5000, _allPackets.length);
          }
          if (_autoScroll) {
            _currentPage = 0;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _searchController.dispose();
    _tableScrollController.dispose();
    super.dispose();
  }

  List<PacketModel> get _filteredPackets {
    var packets = _allPackets;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      packets = packets.where((p) =>
        p.sourceIP.toLowerCase().contains(q) ||
        p.destinationIP.toLowerCase().contains(q) ||
        p.protocol.toLowerCase().contains(q) ||
        p.packetId.toLowerCase().contains(q) ||
        p.macAddress.toLowerCase().contains(q) ||
        p.attackType?.toLowerCase().contains(q) == true
      ).toList();
    }
    if (_statusFilter != 'All') {
      packets = packets.where((p) =>
        p.packetStatus.toLowerCase() == _statusFilter.toLowerCase()
      ).toList();
    }
    if (_protocolFilter != 'All') {
      packets = packets.where((p) =>
        p.protocol.toUpperCase() == _protocolFilter.toUpperCase()
      ).toList();
    }
    return packets;
  }

  List<PacketModel> get _paginatedPackets {
    final filtered = _filteredPackets;
    final start = _currentPage * _pageSize;
    if (start >= filtered.length) {
      return [];
    }
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  int get _totalPages {
    final total = _filteredPackets.length;
    if (total == 0) return 1;
    return (total / _pageSize).ceil();
  }

  Color _rowColor(PacketModel packet) {
    if (packet.packetStatus == 'Malicious') return AppColors.danger.withOpacity(0.08);
    if (packet.packetStatus == 'Suspicious') return AppColors.warning.withOpacity(0.06);
    return Colors.transparent;
  }

  String _formatPorts(PacketModel packet) {
    return '${packet.sourcePort}:${packet.destinationPort}';
  }

  void _toggleSimulation() {
    final provider = context.read<AppProvider>();
    if (_isRunning) {
      provider.stopSimulation();
      setState(() {
        _isRunning = false;
        _isPaused = false;
      });
    } else {
      provider.startSimulation();
      setState(() {
        _isRunning = true;
        _isPaused = false;
      });
    }
  }

  void _togglePause() {
    final provider = context.read<AppProvider>();
    if (_isPaused) {
      provider.trafficSimulator.pause();
    } else {
      provider.trafficSimulator.pause();
    }
    setState(() {
      _isPaused = provider.trafficSimulator.isPaused;
    });
  }

  void _onPatternChanged(TrafficPattern? pattern) {
    if (pattern == null) return;
    setState(() => _selectedPattern = pattern);
    final provider = context.read<AppProvider>();
    provider.trafficSimulator.updateConfig(pattern: pattern);
  }

  Future<void> _exportData() async {
    final packets = _paginatedPackets;
    if (packets.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('No packets to export'), backgroundColor: AppColors.warning),
        );
      }
      return;
    }
    final encoder = const JsonEncoder.withIndent('  ');
    final json = encoder.convert(packets.map((p) => p.toMap()).toList());
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${packets.length} packets to clipboard'), backgroundColor: AppColors.safe),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPackets;
    final pagePackets = _paginatedPackets;
    final totalPages = _totalPages;

    return Column(
      children: [
        _buildTopBar(),
        const SizedBox(height: 12),
        _buildControlsRow(),
        const SizedBox(height: 12),
        _buildTableHeader(),
        Expanded(child: _buildTableBody(pagePackets)),
        _buildPagination(filtered.length, totalPages),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          const Text('Traffic Monitor', style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          )),
          const SizedBox(width: 12),
          StatusIndicator(
            active: _isRunning,
            label: _isRunning ? (_isPaused ? 'Paused' : 'Live') : 'Stopped',
            activeColor: _isRunning ? (_isPaused ? AppColors.warning : AppColors.safe) : null,
          ),
          const Spacer(),
          SizedBox(
            width: 240,
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() {
                _searchQuery = v;
                _currentPage = 0;
              }),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Search IP, protocol, ID...',
                prefixIcon: Icon(Icons.search, size: 20, color: AppColors.textDim),
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                  borderSide: BorderSide(color: AppColors.cardBorder),
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.inbox, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  '${_allPackets.length} packets',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _ControlButton(
            icon: _isRunning ? Icons.stop : Icons.play_arrow,
            label: _isRunning ? 'Stop' : 'Start',
            color: _isRunning ? AppColors.danger : AppColors.safe,
            onTap: _toggleSimulation,
          ),
          if (_isRunning) ...[
            const SizedBox(width: 8),
            _ControlButton(
              icon: _isPaused ? Icons.play_arrow : Icons.pause,
              label: _isPaused ? 'Resume' : 'Pause',
              color: AppColors.warning,
              onTap: _togglePause,
            ),
          ],
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<TrafficPattern>(
                value: _selectedPattern,
                isDense: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                items: TrafficPattern.values.map((p) {
                  return DropdownMenuItem(
                    value: p,
                    child: Text(_patternLabels[p] ?? p.name, style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: _onPatternChanged,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Status:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(width: 6),
              SizedBox(
                width: 110,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _statusFilter,
                    isDense: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    items: _statusOptions.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _statusFilter = v;
                          _currentPage = 0;
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Protocol:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(width: 6),
              SizedBox(
                width: 100,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _protocolFilter,
                    isDense: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    items: _protocolOptions.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _protocolFilter = v;
                          _currentPage = 0;
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Auto-scroll', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(width: 4),
              SizedBox(
                height: 24,
                child: Switch(
                  value: _autoScroll,
                  onChanged: (v) => setState(() => _autoScroll = v),
                  activeColor: AppColors.accent,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          _ControlButton(
            icon: Icons.download,
            label: 'Export',
            color: AppColors.accent,
            onTap: _exportData,
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        controller: _tableScrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _tableWidth, // IMPORTANT
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: const [
                SizedBox(width: 90, child: Text('Time')),
                SizedBox(width: 140, child: Text('Source IP')),
                SizedBox(width: 140, child: Text('Dest IP')),
                SizedBox(width: 60, child: Text('Proto')),
                SizedBox(width: 100, child: Text('Ports')),
                SizedBox(width: 70, child: Text('Size')),
                SizedBox(width: 80, child: Text('Flags')),
                SizedBox(width: 80, child: Text('Threat')),
                SizedBox(width: 90, child: Text('Status')),
                SizedBox(width: 90, child: Text('Risk Score')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _headerCell(String label, double width) {
    return SizedBox(
      width: width,
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTableBody(List<PacketModel> packets) {
    if (packets.isEmpty) {
      return const EmptyState(
        icon: Icons.traffic,
        title: 'No packets',
        subtitle: 'Start the simulation to see live traffic',
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Scrollbar(
        thumbVisibility: true,
        controller: _tableScrollController,
        child: SingleChildScrollView(
          controller: _tableScrollController,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: _tableWidth,
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: packets.length,
              itemBuilder: (context, index) {
                return _buildPacketRow(packets[index]);
              },
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildPacketRow(PacketModel packet) {
    final isThreat = packet.packetStatus == 'Malicious' ||
        packet.packetStatus == 'Suspicious';

    return Container(
      width: _tableWidth,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _rowColor(packet),
        border: const Border(
          bottom: BorderSide(
            color: AppColors.dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          _cell(Formatters.formatTime(packet.timestamp), 90, AppColors.textDim),

          _cell(
            packet.sourceIP,
            140,
            isThreat ? AppColors.danger : AppColors.textPrimary,
          ),

          _cell(
            packet.destinationIP,
            140,
            isThreat ? AppColors.danger : AppColors.textPrimary,
          ),

          _cell(packet.protocol, 60, AppColors.accent),

          _cell(_formatPorts(packet), 100, AppColors.textSecondary),

          _cell(
            Formatters.formatBytes(packet.packetSize),
            70,
            AppColors.textSecondary,
          ),

          _cell(packet.tcpFlags, 80, AppColors.textSecondary),

          _cell(
            packet.severity ?? 'Normal',
            80,
            _threatColor(packet.severity),
          ),

          _cell(
            packet.packetStatus,
            90,
            _statusColor(packet.packetStatus),
          ),

          _cell(
            packet.riskScore.toStringAsFixed(3),
            90, // Same as header
            _riskScoreColor(packet.riskScore),
          ),
        ],
      ),
    );
  }


  Widget _cell(String text, double width, Color color) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
        style: TextStyle(
          color: color,
          fontSize: 12,
        ),
      ),
    );
  }

  Color _threatColor(String? severity) {
    switch (severity?.toLowerCase()) {
      case 'critical': return AppColors.critical;
      case 'high': return AppColors.danger;
      case 'medium': return AppColors.warning;
      case 'low': return AppColors.warning;
      default: return AppColors.safe;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'malicious': return AppColors.danger;
      case 'suspicious': return AppColors.warning;
      default: return AppColors.safe;
    }
  }

  Color _riskScoreColor(double score) {
    if (score >= 0.8) return AppColors.critical;
    if (score >= 0.5) return AppColors.danger;
    if (score >= 0.3) return AppColors.warning;
    return AppColors.safe;
  }

  Widget _buildPagination(int totalItems, int totalPages) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.dividerColor)),
      ),
      child: Row(
        children: [
          Text(
            'Showing ${_paginatedPackets.length} of $totalItems packets',
            style: const TextStyle(color: AppColors.textDim, fontSize: 12),
          ),
          const Spacer(),
          if (totalPages > 1) ...[
            _pageButton(Icons.chevron_left, 'Previous', _currentPage > 0, () {
              setState(() => _currentPage--);
            }),
            const SizedBox(width: 8),
            Text(
              'Page ${_currentPage + 1} of $totalPages',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(width: 8),
            _pageButton(Icons.chevron_right, 'Next', _currentPage < totalPages - 1, () {
              setState(() => _currentPage++);
            }),
          ],
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Per page:', style: TextStyle(color: AppColors.textDim, fontSize: 11)),
                const SizedBox(width: 4),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _pageSize,
                    isDense: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary, size: 18),
                    items: [25, 50, 100, 200].map((s) {
                      return DropdownMenuItem(value: s, child: Text('$s', style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _pageSize = v;
                          _currentPage = 0;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageButton(IconData icon, String tooltip, bool enabled, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: enabled ? AppColors.surfaceLight : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: enabled ? AppColors.cardBorder : AppColors.dividerColor),
          ),
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.textSecondary : AppColors.textDim,
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
