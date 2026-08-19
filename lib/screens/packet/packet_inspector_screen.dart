import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../core/models/packet_model.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class PacketInspectorScreen extends StatefulWidget {
  const PacketInspectorScreen({super.key});

  @override
  State<PacketInspectorScreen> createState() => _PacketInspectorScreenState();
}

class _PacketInspectorScreenState extends State<PacketInspectorScreen> {
  final List<PacketModel> _packets = [];
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<PacketModel>? _subscription;

  String _searchQuery = '';
  String _severityFilter = 'All';
  String _statusFilter = 'All';
  String _sortColumn = 'timestamp';
  bool _sortAscending = false;

  static const List<String> _severityOptions = ['All', 'Low', 'Medium', 'High', 'Critical'];
  static const List<String> _statusOptions = ['All', 'Normal', 'Suspicious', 'Malicious'];

  static const List<_SortOption> _sortOptions = [
    _SortOption('timestamp', 'Time'),
    _SortOption('sourceIP', 'Source IP'),
    _SortOption('destinationIP', 'Dest IP'),
    _SortOption('protocol', 'Protocol'),
    _SortOption('riskScore', 'Risk Score'),
    _SortOption('packetStatus', 'Status'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  void _initialize() {
    final sim = context.read<AppProvider>().trafficSimulator;
    final existing = sim.getRecentPackets(500);
    if (existing.isNotEmpty) {
      setState(() => _packets.addAll(existing.reversed));
    }
    _subscription = sim.packetStream.listen((packet) {
      if (mounted) {
        setState(() {
          _packets.insert(0, packet);
          if (_packets.length > 5000) {
            _packets.removeRange(5000, _packets.length);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<PacketModel> get _filteredPackets {
    var packets = _packets;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      packets = packets.where((p) =>
        p.sourceIP.toLowerCase().contains(q) ||
        p.destinationIP.toLowerCase().contains(q) ||
        p.protocol.toLowerCase().contains(q) ||
        '${p.sourcePort}'.contains(q) ||
        '${p.destinationPort}'.contains(q) ||
        p.packetId.toLowerCase().contains(q) ||
        p.macAddress.toLowerCase().contains(q) ||
        p.attackType?.toLowerCase().contains(q) == true
      ).toList();
    }
    if (_severityFilter != 'All') {
      packets = packets.where((p) =>
        p.severity?.toLowerCase() == _severityFilter.toLowerCase()
      ).toList();
    }
    if (_statusFilter != 'All') {
      packets = packets.where((p) =>
        p.packetStatus.toLowerCase() == _statusFilter.toLowerCase()
      ).toList();
    }
    _applySort(packets);
    return packets;
  }

  void _applySort(List<PacketModel> packets) {
    final asc = _sortAscending;
    switch (_sortColumn) {
      case 'sourceIP':
        packets.sort((a, b) => asc ? a.sourceIP.compareTo(b.sourceIP) : b.sourceIP.compareTo(a.sourceIP));
        break;
      case 'destinationIP':
        packets.sort((a, b) => asc ? a.destinationIP.compareTo(b.destinationIP) : b.destinationIP.compareTo(a.destinationIP));
        break;
      case 'protocol':
        packets.sort((a, b) => asc ? a.protocol.compareTo(b.protocol) : b.protocol.compareTo(a.protocol));
        break;
      case 'riskScore':
        packets.sort((a, b) => asc ? a.riskScore.compareTo(b.riskScore) : b.riskScore.compareTo(a.riskScore));
        break;
      case 'packetStatus':
        packets.sort((a, b) => asc ? a.packetStatus.compareTo(b.packetStatus) : b.packetStatus.compareTo(a.packetStatus));
        break;
      default:
        packets.sort((a, b) => asc ? a.timestamp.compareTo(b.timestamp) : b.timestamp.compareTo(a.timestamp));
    }
  }

  void _openDetail(PacketModel packet) {
    showDialog(
      context: context,
      useSafeArea: false,
      builder: (ctx) => _PacketDetailDialog(packet: packet),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packets = _filteredPackets;

    return Column(
      children: [
        _buildSearchAndFilterBar(),
        const SizedBox(height: 12),
        _buildSortBar(),
        const SizedBox(height: 8),
        Expanded(child: _buildPacketList(packets)),
      ],
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          const Text('Packet Inspector', style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          )),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Text(
              '${_packets.length} packets',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 220,
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Search IP, protocol, port...',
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
          _filterDropdown('Severity', _severityFilter, _severityOptions, (v) {
            if (v != null) setState(() => _severityFilter = v);
          }, 110),
          const SizedBox(width: 8),
          _filterDropdown('Status', _statusFilter, _statusOptions, (v) {
            if (v != null) setState(() => _statusFilter = v);
          }, 110),
        ],
      ),
    );
  }

  Widget _filterDropdown(String label, String value, List<String> options, ValueChanged<String?> onChanged, double width) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          dropdownColor: AppColors.surface,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
          icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          onChanged: onChanged,
          items: options.map((s) {
            return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12)));
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSortBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          const Text('Sort by:', style: TextStyle(color: AppColors.textDim, fontSize: 12)),
          const SizedBox(width: 8),
          ..._sortOptions.map((opt) {
            final isSelected = _sortColumn == opt.key;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (_sortColumn == opt.key) {
                        _sortAscending = !_sortAscending;
                      } else {
                        _sortColumn = opt.key;
                        _sortAscending = false;
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.accent.withOpacity(0.12) : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: isSelected ? AppColors.accent.withOpacity(0.3) : AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          opt.label,
                          style: TextStyle(
                            color: isSelected ? AppColors.accent : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 4),
                          Icon(
                            _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                            size: 12,
                            color: AppColors.accent,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPacketList(List<PacketModel> packets) {
    if (packets.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2,
        title: 'No packets',
        subtitle: 'Run the simulation to inspect packets',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: packets.length,
      itemBuilder: (context, index) {
        final packet = packets[index];
        return _PacketListTile(
          packet: packet,
          onTap: () => _openDetail(packet),
        );
      },
    );
  }
}

class _SortOption {
  final String key;
  final String label;
  const _SortOption(this.key, this.label);
}

class _PacketListTile extends StatelessWidget {
  final PacketModel packet;
  final VoidCallback onTap;

  const _PacketListTile({required this.packet, required this.onTap});

  Color _tileColor() {
    switch (packet.packetStatus.toLowerCase()) {
      case 'malicious': return AppColors.danger.withOpacity(0.06);
      case 'suspicious': return AppColors.warning.withOpacity(0.04);
      default: return Colors.transparent;
    }
  }

  Color _statusColor() {
    switch (packet.packetStatus.toLowerCase()) {
      case 'malicious': return AppColors.danger;
      case 'suspicious': return AppColors.warning;
      default: return AppColors.safe;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: _tileColor() != Colors.transparent
            ? _statusColor().withOpacity(0.3)
            : AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  color: _statusColor(),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          packet.protocol,
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${packet.sourceIP}:${packet.sourcePort} \u2192 ${packet.destinationIP}:${packet.destinationPort}',
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                        ),
                        if (packet.attackType != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              packet.attackType!,
                              style: const TextStyle(color: AppColors.danger, fontSize: 10, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          Formatters.formatTime(packet.timestamp),
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Size: ${Formatters.formatBytes(packet.packetSize)}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Flags: ${packet.tcpFlags}',
                          style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                        ),
                        if (packet.severity != null && packet.severity != 'Normal') ...[
                          const SizedBox(width: 8),
                          SeverityBadge(severity: packet.severity!, fontSize: 9),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    packet.packetStatus,
                    style: TextStyle(
                      color: _statusColor(),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.formatRiskScore(packet.riskScore),
                    style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppColors.textDim, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _PacketDetailDialog extends StatelessWidget {
  final PacketModel packet;

  const _PacketDetailDialog({required this.packet});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: SizedBox(
        width: 700,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRiskScoreBar(),
                    const SizedBox(height: 16),
                    _buildSection('General Information', [
                      _detailRow('Packet ID', packet.packetId, canCopy: true),
                      _detailRow('Timestamp', Formatters.formatDateTime(packet.timestamp)),
                      _detailRow('Packet Size', '${Formatters.formatBytes(packet.packetSize)} (${packet.packetSize} bytes)'),
                      _detailRow('Payload Size', '${Formatters.formatBytes(packet.payloadSize)} (${packet.payloadSize} bytes)'),
                      _detailRow('Session ID', packet.sessionId),
                    ]),
                    const SizedBox(height: 16),
                    _buildSection('Network Layer', [
                      _detailRow('Source IP', packet.sourceIP),
                      _detailRow('Destination IP', packet.destinationIP),
                      _detailRow('MAC Address', packet.macAddress),
                      _detailRow('Protocol', packet.protocol),
                      _detailRow('Application Protocol', packet.applicationProtocol),
                      _detailRow('TTL', '${packet.ttl}'),
                      _detailRow('Country', packet.country),
                      _detailRow('ISP', packet.isp),
                    ]),
                    const SizedBox(height: 16),
                    _buildSection('Transport Layer', [
                      _detailRow('Source Port', '${packet.sourcePort}'),
                      _detailRow('Destination Port', '${packet.destinationPort}'),
                      _detailRow('Window Size', '${packet.windowSize}'),
                      _detailRow('Sequence Number', '${packet.sequenceNumber}'),
                      _detailRow('Acknowledgment Number', '${packet.acknowledgementNumber}'),
                      _detailRow('TCP Flags', packet.tcpFlags),
                    ]),
                    const SizedBox(height: 16),
                    _buildSection('Application Layer', [
                      _detailRow('Application Protocol', packet.applicationProtocol),
                      _detailRow('Operating System', packet.operatingSystem),
                    ]),
                    const SizedBox(height: 16),
                    _buildSection('Threat Analysis', [
                      _detailRow('Packet Status', packet.packetStatus),
                      if (packet.attackType != null)
                        _detailRow('Attack Type', packet.attackType!),
                      if (packet.severity != null)
                        _detailRow('Severity', packet.severity!),
                      if (packet.threatScore != null)
                        _detailRow('Threat Score', Formatters.formatRiskScore(packet.threatScore!)),
                      if (packet.detectionRule != null)
                        _detailRow('Detection Rule', packet.detectionRule!),
                      if (packet.threatDescription != null)
                        _detailRow('Threat Description', packet.threatDescription!),
                      if (packet.recommendedAction != null)
                        _detailRow('Recommended Action', packet.recommendedAction!),
                      if (packet.confidence != null)
                        _detailRow('Confidence', '${(packet.confidence! * 100).toStringAsFixed(1)}%'),
                      _detailRow('Risk Score', Formatters.formatRiskScore(packet.riskScore)),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _headerIconColor().withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.inventory_2, color: _headerIconColor(), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Packet Details',
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${packet.protocol} | ${packet.sourceIP}:${packet.sourcePort} \u2192 ${packet.destinationIP}:${packet.destinationPort}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _iconButton(Icons.copy, 'Copy ID', () {
                Clipboard.setData(ClipboardData(text: packet.packetId));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Packet ID copied'), backgroundColor: AppColors.safe, duration: Duration(seconds: 1)),
                );
              }),
              const SizedBox(width: 8),
              _iconButton(Icons.download, 'Export', () {
                final encoder = const JsonEncoder.withIndent('  ');
                final json = encoder.convert(packet.toMap());
                Clipboard.setData(ClipboardData(text: json));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Packet data exported to clipboard'), backgroundColor: AppColors.safe, duration: Duration(seconds: 1)),
                );
              }),
              const SizedBox(width: 8),
              _iconButton(Icons.close, 'Close', () => Navigator.of(context).pop()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }

  Color _headerIconColor() {
    switch (packet.packetStatus.toLowerCase()) {
      case 'malicious': return AppColors.danger;
      case 'suspicious': return AppColors.warning;
      default: return AppColors.safe;
    }
  }

  Widget _buildRiskScoreBar() {
    final score = packet.riskScore.clamp(0.0, 1.0);
    Color barColor;
    if (score >= 0.8) {
      barColor = AppColors.critical;
    } else if (score >= 0.5) {
      barColor = AppColors.danger;
    } else if (score >= 0.3) {
      barColor = AppColors.warning;
    } else {
      barColor = AppColors.safe;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Risk Score', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const Spacer(),
              Text(
                Formatters.formatRiskScore(packet.riskScore),
                style: TextStyle(color: barColor, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: score,
                child: Container(
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(color: barColor.withOpacity(0.4), blurRadius: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Safe', style: TextStyle(color: AppColors.textDim, fontSize: 10)),
              const Spacer(),
              Text('Critical', style: TextStyle(color: AppColors.textDim, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool canCopy = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textDim, fontSize: 12),
            ),
          ),
          Expanded(
            child: canCopy
                ? GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: value));
                    },
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            value,
                            style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.copy, size: 12, color: AppColors.textDim),
                      ],
                    ),
                  )
                : Text(
                    value,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ],
      ),
    );
  }
}
