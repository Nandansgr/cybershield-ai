import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/app_provider.dart';
import '../../core/models/threat_log_model.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class ThreatLogsScreen extends StatefulWidget {
  const ThreatLogsScreen({super.key});

  @override
  State<ThreatLogsScreen> createState() => _ThreatLogsScreenState();
}

class _ThreatLogsScreenState extends State<ThreatLogsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _horizontalScroll = ScrollController();

  String _searchQuery = '';
  String _severityFilter = 'All';
  String _statusFilter = 'All';
  DateTimeRange? _dateRange;
  int _currentPage = 0;
  int _pageSize = 25;
  String _sortColumn = 'timestamp';
  bool _sortAscending = false;

  List<ThreatLogModel> _allLogs = [];
  bool _isLoading = true;

  static const List<String> _severityOptions = ['All', 'Low', 'Medium', 'High', 'Critical'];
  static const List<String> _statusOptions = ['All', 'Acknowledged', 'Investigating', 'Resolved', 'False Positive'];
  static const List<String> _statusUpdateOptions = ['Acknowledged', 'Investigating', 'Resolved', 'False Positive'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogs());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _horizontalScroll.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    try {
      final db = context.read<AppProvider>().dbHelper;
      final maps = await db.getThreatLogs(limit: 10000);
      setState(() {
        _allLogs = maps.map((m) => ThreatLogModel.fromMap(m)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading logs: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  List<ThreatLogModel> get _filteredLogs {
    var logs = _allLogs;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      logs = logs.where((l) =>
        l.packetId.toLowerCase().contains(q) ||
        l.attackType.toLowerCase().contains(q) ||
        l.detectionRule.toLowerCase().contains(q) ||
        l.logId.toLowerCase().contains(q)
      ).toList();
    }
    if (_severityFilter != 'All') {
      logs = logs.where((l) => l.severity.toLowerCase() == _severityFilter.toLowerCase()).toList();
    }
    if (_statusFilter != 'All') {
      logs = logs.where((l) => l.status.toLowerCase() == _statusFilter.toLowerCase()).toList();
    }
    if (_dateRange != null) {
      logs = logs.where((l) =>
        l.timestamp.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
        l.timestamp.isBefore(_dateRange!.end.add(const Duration(days: 1)))
      ).toList();
    }
    logs.sort((a, b) {
      int cmp;
      switch (_sortColumn) {
        case 'logId': cmp = a.logId.compareTo(b.logId); break;
        case 'packetId': cmp = a.packetId.compareTo(b.packetId); break;
        case 'attackType': cmp = a.attackType.compareTo(b.attackType); break;
        case 'severity': cmp = _severityIndex(a.severity).compareTo(_severityIndex(b.severity)); break;
        case 'detectionRule': cmp = a.detectionRule.compareTo(b.detectionRule); break;
        case 'timestamp': cmp = a.timestamp.compareTo(b.timestamp); break;
        case 'status': cmp = a.status.compareTo(b.status); break;
        case 'actionTaken': cmp = (a.actionTaken ?? '').compareTo(b.actionTaken ?? ''); break;
        default: cmp = a.timestamp.compareTo(b.timestamp);
      }
      return _sortAscending ? cmp : -cmp;
    });
    return logs;
  }

  int _severityIndex(String s) {
    switch (s.toLowerCase()) {
      case 'critical': return 5;
      case 'high': return 4;
      case 'medium': return 3;
      case 'low': return 2;
      default: return 1;
    }
  }

  List<ThreatLogModel> get _paginatedLogs {
    final filtered = _filteredLogs;
    final start = _currentPage * _pageSize;
    if (start >= filtered.length) return [];
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  int get _totalPages {
    final total = _filteredLogs.length;
    if (total == 0) return 1;
    return (total / _pageSize).ceil();
  }

  void _onSort(String column) {
    setState(() {
      if (_sortColumn == column) {
        _sortAscending = !_sortAscending;
      } else {
        _sortColumn = column;
        _sortAscending = false;
      }
    });
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      initialDateRange: _dateRange ?? DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
        _currentPage = 0;
      });
    }
  }

  Future<void> _exportToCsv() async {
    final logs = _filteredLogs;
    if (logs.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No logs to export'), backgroundColor: AppColors.warning),
        );
      }
      return;
    }

    final rows = <List<String>>[
      ['Log ID', 'Packet ID', 'Attack Type', 'Severity', 'Detection Rule', 'Timestamp', 'Status', 'Action Taken', 'Comment']
    ];
    for (final l in logs) {
      rows.add([
        l.logId,
        l.packetId,
        l.attackType,
        l.severity,
        l.detectionRule,
        l.timestamp.toIso8601String(),
        l.status,
        l.actionTaken ?? '',
        l.comment ?? '',
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'Export Threat Logs',
      fileName: 'threat_logs_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (result != null) {
      await File(result).writeAsString(csv);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported ${logs.length} logs to CSV'), backgroundColor: AppColors.safe),
        );
      }
    }
  }

  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Clear All Logs', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Are you sure? This action cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await context.read<AppProvider>().dbHelper.clearAllData();
      await _loadLogs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All logs cleared'), backgroundColor: AppColors.safe),
        );
      }
    }
  }

  Future<void> _updateLogStatus(ThreatLogModel log, String newStatus) async {
    final db = context.read<AppProvider>().dbHelper;
    final map = log.toMap();
    map['status'] = newStatus;
    await db.insertThreatLog(map);
    await _loadLogs();
  }

  Future<void> _editComment(ThreatLogModel log) async {
    final controller = TextEditingController(text: log.comment ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Edit Comment', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Enter comment...',
            hintStyle: TextStyle(color: AppColors.textDim),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save', style: TextStyle(color: AppColors.accent)),
          ),
        ],
      ),
    );
    if (result != null) {
      final db = context.read<AppProvider>().dbHelper;
      final map = log.toMap();
      map['comment'] = result.isEmpty ? null : result;
      await db.insertThreatLog(map);
      await _loadLogs();
    }
    controller.dispose();
  }

  Future<void> _editActionTaken(ThreatLogModel log) async {
    final controller = TextEditingController(text: log.actionTaken ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Edit Action Taken', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Enter action taken...',
            hintStyle: TextStyle(color: AppColors.textDim),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Save', style: TextStyle(color: AppColors.accent)),
          ),
        ],
      ),
    );
    if (result != null) {
      final db = context.read<AppProvider>().dbHelper;
      final map = log.toMap();
      map['actionTaken'] = result.isEmpty ? null : result;
      await db.insertThreatLog(map);
      await _loadLogs();
    }
    controller.dispose();
  }

  void _showDetailDialog(ThreatLogModel log) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        contentPadding: EdgeInsets.zero,
        content: Container(
          width: 520,
          constraints: const BoxConstraints(maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.dividerColor)),
                ),
                child: Row(
                  children: [
                    SeverityBadge(severity: log.severity),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(log.attackType, style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textDim),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _detailRow('Log ID', log.logId),
                      _detailRow('Packet ID', log.packetId),
                      _detailRow('Attack Type', log.attackType),
                      _detailRow('Severity', log.severity),
                      _detailRow('Detection Rule', log.detectionRule),
                      _detailRow('Timestamp', Formatters.formatDateTime(log.timestamp)),
                      _detailRow('Status', log.status),
                      _detailRow('Action Taken', log.actionTaken ?? '-'),
                      _detailRow('Comment', log.comment ?? '-'),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.dividerColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('Action'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _editActionTaken(log);
                      },
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      icon: const Icon(Icons.comment, size: 18),
                      label: const Text('Comment'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _editComment(log);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLogs;
    final pageLogs = _paginatedLogs;
    final totalPages = _totalPages;

    return Column(
      children: [
        _buildTopBar(),
        const SizedBox(height: 12),
        _buildFilterBar(),
        const SizedBox(height: 12),
        if (_isLoading)
          const Expanded(
            child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
          )
        else ...[
          Expanded(child: _buildDataTable(pageLogs)),
          _buildPagination(filtered.length, totalPages),
        ],
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          const Text('Threat Logs', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Text('${_allLogs.length} total', style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ),
          const Spacer(),
          SizedBox(
            width: 220,
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() {
                _searchQuery = v;
                _currentPage = 0;
              }),
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Search IP, attack, rule...',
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
          _ActionButton(
            icon: Icons.file_download,
            label: 'Export CSV',
            color: AppColors.accent,
            onTap: _exportToCsv,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            icon: Icons.refresh,
            label: 'Refresh',
            color: AppColors.info,
            onTap: _loadLogs,
          ),
          const SizedBox(width: 8),
          _ActionButton(
            icon: Icons.delete_sweep,
            label: 'Clear',
            color: AppColors.danger,
            onTap: _clearLogs,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Severity:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(width: 6),
              SizedBox(
                width: 110,
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _severityFilter,
                    isDense: true,
                    dropdownColor: AppColors.surface,
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                    items: _severityOptions.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13)));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() { _severityFilter = v; _currentPage = 0; });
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
              const Text('Status:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(width: 6),
              SizedBox(
                width: 130,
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
                      if (v != null) setState(() { _statusFilter = v; _currentPage = 0; });
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          _ActionButton(
            icon: Icons.date_range,
            label: _dateRange != null
                ? '${DateFormat('MMM dd').format(_dateRange!.start)} - ${DateFormat('MMM dd').format(_dateRange!.end)}'
                : 'Date Range',
            color: _dateRange != null ? AppColors.accent : AppColors.textDim,
            onTap: _pickDateRange,
          ),
          if (_dateRange != null) ...[
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => setState(() { _dateRange = null; _currentPage = 0; }),
              child: const Icon(Icons.close, size: 16, color: AppColors.textDim),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDataTable(List<ThreatLogModel> logs) {
    if (logs.isEmpty) {
      return const EmptyState(
        icon: Icons.shield,
        title: 'No threat logs',
        subtitle: 'No logs match the current filters',
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _horizontalScroll,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppColors.surfaceLight),
            dataRowMinHeight: 40,
            dataRowMaxHeight: 48,
            headingTextStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5),
            dataTextStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
            sortColumnIndex: _sortColumnIndex(),
            sortAscending: _sortAscending,
            columns: [
              _sortColumnDef('Log ID', 'logId'),
              _sortColumnDef('Packet ID', 'packetId'),
              _sortColumnDef('Attack Type', 'attackType'),
              _sortColumnDef('Severity', 'severity'),
              _sortColumnDef('Detection Rule', 'detectionRule'),
              _sortColumnDef('Timestamp', 'timestamp'),
              _sortColumnDef('Status', 'status'),
              _sortColumnDef('Action Taken', 'actionTaken'),
              const DataColumn(label: Text('Comment')),
              const DataColumn(label: Text('')),
            ],
            rows: logs.map((log) => DataRow(
              color: WidgetStateProperty.all(_rowColor(log.severity)),
              onSelectChanged: (_) => _showDetailDialog(log),
              cells: [
                DataCell(Text(log.logId, overflow: TextOverflow.ellipsis)),
                DataCell(Text(log.packetId, overflow: TextOverflow.ellipsis)),
                DataCell(Text(log.attackType)),
                DataCell(SeverityBadge(severity: log.severity, fontSize: 10)),
                DataCell(Text(log.detectionRule, overflow: TextOverflow.ellipsis)),
                DataCell(Text(Formatters.formatDateTime(log.timestamp), style: const TextStyle(fontSize: 11, color: AppColors.textDim))),
                DataCell(_buildStatusChip(log.status)),
                DataCell(Text(log.actionTaken ?? '-', overflow: TextOverflow.ellipsis)),
                DataCell(Text(log.comment ?? '-', overflow: TextOverflow.ellipsis)),
                DataCell(_buildRowActions(log)),
              ],
            )).toList(),
          ),
        ),
      ),
    );
  }

  int? _sortColumnIndex() {
    const cols = ['logId', 'packetId', 'attackType', 'severity', 'detectionRule', 'timestamp', 'status', 'actionTaken'];
    final idx = cols.indexOf(_sortColumn);
    return idx >= 0 ? idx : null;
  }

  DataColumn _sortColumnDef(String label, String column) {
    return DataColumn(
      label: Text(label),
      onSort: (_, __) => _onSort(column),
    );
  }

  Color _rowColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical': return AppColors.critical.withOpacity(0.06);
      case 'high': return AppColors.danger.withOpacity(0.04);
      case 'medium': return AppColors.warning.withOpacity(0.03);
      default: return Colors.transparent;
    }
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'acknowledged': color = AppColors.info; break;
      case 'investigating': color = AppColors.warning; break;
      case 'resolved': color = AppColors.safe; break;
      case 'false positive': color = AppColors.textDim; break;
      default: color = AppColors.textSecondary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildRowActions(ThreatLogModel log) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 16, color: AppColors.textDim),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      color: AppColors.surface,
      onSelected: (value) {
        if (value == 'detail') {
          _showDetailDialog(log);
        } else if (value == 'comment') {
          _editComment(log);
        } else if (value == 'action') {
          _editActionTaken(log);
        } else {
          _updateLogStatus(log, value);
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: 'detail', child: ListTile(leading: Icon(Icons.info_outline, size: 18, color: AppColors.accent), title: Text('View Details', style: TextStyle(fontSize: 13)), dense: true, contentPadding: EdgeInsets.zero)),
        const PopupMenuItem(value: 'comment', child: ListTile(leading: Icon(Icons.comment, size: 18, color: AppColors.info), title: Text('Edit Comment', style: TextStyle(fontSize: 13)), dense: true, contentPadding: EdgeInsets.zero)),
        const PopupMenuItem(value: 'action', child: ListTile(leading: Icon(Icons.edit, size: 18, color: AppColors.warning), title: Text('Edit Action', style: TextStyle(fontSize: 13)), dense: true, contentPadding: EdgeInsets.zero)),
        const PopupMenuDivider(),
        ..._statusUpdateOptions.map((s) => PopupMenuItem(
          value: s,
          child: ListTile(
            leading: Icon(Icons.circle, size: 14, color: _statusColor(s)),
            title: Text(s, style: const TextStyle(fontSize: 13)),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
        )),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'acknowledged': return AppColors.info;
      case 'investigating': return AppColors.warning;
      case 'resolved': return AppColors.safe;
      case 'false positive': return AppColors.textDim;
      default: return AppColors.textSecondary;
    }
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
            'Showing ${_paginatedLogs.length} of $totalItems logs',
            style: const TextStyle(color: AppColors.textDim, fontSize: 12),
          ),
          const Spacer(),
          if (totalPages > 1) ...[
            _pageButton(Icons.chevron_left, _currentPage > 0, () {
              setState(() => _currentPage--);
            }),
            const SizedBox(width: 8),
            Text(
              'Page ${_currentPage + 1} of $totalPages',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(width: 8),
            _pageButton(Icons.chevron_right, _currentPage < totalPages - 1, () {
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
                    items: [10, 25, 50, 100].map((s) {
                      return DropdownMenuItem(value: s, child: Text('$s', style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() { _pageSize = v; _currentPage = 0; });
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

  Widget _pageButton(IconData icon, bool enabled, VoidCallback onTap) {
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
          child: Icon(icon, size: 16, color: enabled ? AppColors.textSecondary : AppColors.textDim),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
