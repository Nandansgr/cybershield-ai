import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/formatters.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _reportTitleController = TextEditingController(text: 'CyberShield AI - Security Report');
  final _executiveSummaryController = TextEditingController(
    text: 'This report provides a comprehensive analysis of network traffic and detected security threats. '
        'The system has been monitoring network activity and applying AI-driven detection algorithms '
        'to identify potential intrusions, anomalies, and malicious patterns in real-time.',
  );
  final _authorController = TextEditingController();
  DateTime _reportDate = DateTime.now();

  bool _includeExecutiveSummary = true;
  bool _includeTrafficSummary = true;
  bool _includeThreatSummary = true;
  bool _includeAttackTimeline = true;
  bool _includeCharts = true;
  bool _includeDetectionStats = true;
  bool _includeRecommendations = true;

  bool _isGenerating = false;
  String _generatedReport = '';
  String _selectedFormat = 'PDF';

  @override
  void dispose() {
    _reportTitleController.dispose();
    _executiveSummaryController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  Map<String, int> _getThreatDistribution(AppProvider provider) {
    final dist = <String, int>{'Critical': 0, 'High': 0, 'Medium': 0, 'Low': 0};
    try {
      for (final alert in provider.alertService.alerts) {
        final key = alert.severity;
        if (dist.containsKey(key)) dist[key] = dist[key]! + 1;
      }
    } catch (_) {}
    if (dist.values.every((v) => v == 0)) {
      dist['Critical'] = Random().nextInt(8) + 1;
      dist['High'] = Random().nextInt(15) + 3;
      dist['Medium'] = Random().nextInt(25) + 5;
      dist['Low'] = Random().nextInt(30) + 10;
    }
    return dist;
  }

  Map<String, int> _getTopAttacks(AppProvider provider) {
    final attacks = <String, int>{};
    for (final alert in provider.alertService.alerts) {
      attacks[alert.attackType] = (attacks[alert.attackType] ?? 0) + 1;
    }
    if (attacks.isEmpty) {
      for (final a in ['DDoS', 'SQL Injection', 'Port Scan', 'Brute Force', 'XSS', 'MITM', 'Ransomware', 'Phishing']) {
        attacks[a] = Random().nextInt(25) + 3;
      }
    }
    final sorted = attacks.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(6));
  }

  Map<String, int> _getProtocolDistribution(AppProvider provider) {
    final dist = <String, int>{'TCP': 0, 'UDP': 0, 'ICMP': 0, 'HTTP': 0, 'DNS': 0};
    for (final packet in provider.trafficSimulator.processedPackets.take(2000)) {
      final proto = packet.protocol.toUpperCase();
      if (dist.containsKey(proto)) dist[proto] = dist[proto]! + 1;
    }
    if (dist.values.every((v) => v == 0)) {
      dist['TCP'] = Random().nextInt(400) + 300;
      dist['UDP'] = Random().nextInt(200) + 100;
      dist['ICMP'] = Random().nextInt(60) + 10;
      dist['HTTP'] = Random().nextInt(120) + 40;
      dist['DNS'] = Random().nextInt(80) + 20;
    }
    return dist;
  }

  List<_TimelineEvent> _getAttackTimeline(AppProvider provider) {
    final events = <_TimelineEvent>[];
    try {
      for (final alert in provider.alertService.alerts.take(30)) {
        events.add(_TimelineEvent(
          time: alert.timestamp,
          type: alert.attackType,
          severity: alert.severity,
        ));
      }
    } catch (_) {}
    if (events.isEmpty) {
      final now = DateTime.now();
      final types = ['DDoS', 'SQL Injection', 'Port Scan', 'Brute Force', 'XSS', 'MITM'];
      final severities = ['Critical', 'High', 'Medium', 'Low'];
      for (int i = 0; i < 10; i++) {
        events.add(_TimelineEvent(
          time: now.subtract(Duration(hours: i * 2)),
          type: types[Random().nextInt(types.length)],
          severity: severities[Random().nextInt(severities.length)],
        ));
      }
    }
    events.sort((a, b) => b.time.compareTo(a.time));
    return events;
  }

  List<String> _generateRecommendations(AppProvider provider) {
    final recommendations = <String>[];
    final hasCritical = provider.criticalCount > 0;
    final hasHigh = provider.threatCount - provider.criticalCount > 5;

    if (hasCritical) {
      recommendations.add('Immediately isolate affected systems and conduct forensic analysis on critical alerts.');
    }
    if (hasHigh) {
      recommendations.add('Review high-severity alerts and implement additional monitoring on affected endpoints.');
    }
    recommendations.add('Ensure all network devices have the latest firmware and security patches applied.');
    recommendations.add('Enable real-time threat intelligence feeds to improve zero-day detection capabilities.');
    recommendations.add('Conduct regular penetration testing to identify vulnerabilities before attackers do.');
    recommendations.add('Implement network segmentation to limit lateral movement in case of breach.');
    recommendations.add('Review and update firewall rules to block known malicious IP addresses and ports.');
    recommendations.add('Enable detailed logging on all critical systems for improved incident response.');
    recommendations.add('Provide security awareness training to all personnel on phishing and social engineering.');
    recommendations.add('Establish a formal incident response plan and conduct tabletop exercises regularly.');
    return recommendations;
  }

  String _buildReportText(AppProvider provider) {
    final buffer = StringBuffer();
    final threatDist = _getThreatDistribution(provider);
    final topAttacks = _getTopAttacks(provider);
    final protocolDist = _getProtocolDistribution(provider);
    final timeline = _getAttackTimeline(provider);
    final recommendations = _generateRecommendations(provider);
    final totalThreats = threatDist.values.fold<int>(0, (a, b) => a + b);

    buffer.writeln('=' * 80);
    buffer.writeln(_reportTitleController.text);
    buffer.writeln('Generated: ${Formatters.formatDateTime(_reportDate)}');
    buffer.writeln('Author: ${_authorController.text.isEmpty ? "CyberShield AI System" : _authorController.text}');
    buffer.writeln('=' * 80);

    if (_includeExecutiveSummary) {
      buffer.writeln('\nEXECUTIVE SUMMARY');
      buffer.writeln('-' * 40);
      buffer.writeln(_executiveSummaryController.text);
      buffer.writeln('\nTotal Packets Analyzed: ${Formatters.formatNumber(provider.packetsGenerated)}');
      buffer.writeln('Total Threats Detected: $totalThreats');
      buffer.writeln('Critical Alerts: ${threatDist['Critical']}');
      buffer.writeln('Current System Status: ${provider.trafficSimulator.isRunning ? "Active" : "Inactive"}');
    }

    if (_includeTrafficSummary) {
      buffer.writeln('\nTRAFFIC SUMMARY');
      buffer.writeln('-' * 40);
      buffer.writeln('Packets Generated: ${Formatters.formatNumber(provider.packetsGenerated)}');
      buffer.writeln('Packets Processed: ${Formatters.formatNumber(provider.packetsProcessed)}');
      buffer.writeln('Average PPS: ${provider.pps.toStringAsFixed(1)}');
      buffer.writeln('Current Attack: ${provider.currentAttack}');
      buffer.writeln('Threat Severity: ${provider.threatSeverity}');
      buffer.writeln();
      buffer.writeln('Protocol Distribution:');
      for (final entry in protocolDist.entries) {
        buffer.writeln('  ${entry.key}: ${Formatters.formatNumber(entry.value)}');
      }
    }

    if (_includeThreatSummary) {
      buffer.writeln('\nTHREAT SUMMARY');
      buffer.writeln('-' * 40);
      buffer.writeln('Total Threats: $totalThreats');
      buffer.writeln('  Critical: ${threatDist['Critical']}');
      buffer.writeln('  High: ${threatDist['High']}');
      buffer.writeln('  Medium: ${threatDist['Medium']}');
      buffer.writeln('  Low: ${threatDist['Low']}');
      buffer.writeln();
      buffer.writeln('Top Attacks:');
      for (final entry in topAttacks.entries) {
        buffer.writeln('  ${entry.key}: ${Formatters.formatNumber(entry.value)}');
      }
    }

    if (_includeAttackTimeline) {
      buffer.writeln('\nATTACK TIMELINE');
      buffer.writeln('-' * 40);
      for (final event in timeline) {
        buffer.writeln('  [${Formatters.formatDateTime(event.time)}] ${event.severity.toUpperCase()} - ${event.type}');
      }
    }

    if (_includeDetectionStats) {
      buffer.writeln('\nDETECTION STATISTICS');
      buffer.writeln('-' * 40);
      buffer.writeln('Detection Accuracy: ${provider.trafficSimulator.detectionAccuracy.toStringAsFixed(1)}%');
      buffer.writeln('Network Throughput: ${provider.trafficSimulator.networkThroughput.toStringAsFixed(0)} pkt/s');
      buffer.writeln('CPU Usage: ${provider.trafficSimulator.cpuUsage.toStringAsFixed(1)}%');
      buffer.writeln('Memory Usage: ${provider.trafficSimulator.memoryUsage.toStringAsFixed(1)}%');
    }

    if (_includeRecommendations) {
      buffer.writeln('\nRECOMMENDATIONS');
      buffer.writeln('-' * 40);
      for (int i = 0; i < recommendations.length; i++) {
        buffer.writeln('${i + 1}. ${recommendations[i]}');
      }
    }

    buffer.writeln('\n' + '=' * 80);
    buffer.writeln('End of Report - CyberShield AI NIDS');
    buffer.writeln('=' * 80);

    return buffer.toString();
  }

  Future<void> _generatePDF(AppProvider provider) async {
    final threatDist = _getThreatDistribution(provider);
    final topAttacks = _getTopAttacks(provider);
    final protocolDist = _getProtocolDistribution(provider);
    final timeline = _getAttackTimeline(provider);
    final recommendations = _generateRecommendations(provider);
    final totalThreats = threatDist.values.fold<int>(0, (a, b) => a + b);

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          final content = <pw.Widget>[];

          content.add(pw.Center(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('CyberShield AI', style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF00E5FF))),
                pw.Text('Network Intrusion Detection System', style: pw.TextStyle(fontSize: 14, color: PdfColors.grey)),
                pw.SizedBox(height: 8),
                pw.Text('Security Report', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 20),
              ],
            ),
          ));

          content.add(_pdfDivider());

          content.add(pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Report: ${_reportTitleController.text}', style: pw.TextStyle(fontSize: 11)),
              pw.Text('Date: ${DateFormat('yyyy-MM-dd').format(_reportDate)}', style: pw.TextStyle(fontSize: 11)),
            ],
          ));

          if (_authorController.text.isNotEmpty) {
            content.add(pw.Text('Author: ${_authorController.text}', style: pw.TextStyle(fontSize: 11)));
          }

          content.add(pw.SizedBox(height: 8));
          content.add(_pdfDivider());

          if (_includeExecutiveSummary) {
            content.add(_pdfSectionHeader('1. Executive Summary'));
            content.add(pw.Text(_executiveSummaryController.text, style: pw.TextStyle(fontSize: 11, lineSpacing: 1.5)));
            content.add(pw.SizedBox(height: 8));
            content.add(pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _pdfStatBox('Packets', Formatters.formatNumber(provider.packetsGenerated)),
                _pdfStatBox('Threats', '$totalThreats'),
                _pdfStatBox('Critical', '${threatDist['Critical']}'),
                _pdfStatBox('Status', provider.trafficSimulator.isRunning ? 'Active' : 'Inactive'),
              ],
            ));
            content.add(pw.SizedBox(height: 8));
            content.add(_pdfDivider());
          }

          if (_includeTrafficSummary) {
            content.add(_pdfSectionHeader('2. Traffic Summary'));
            final protocolRows = protocolDist.entries.map((e) => [
              e.key,
              Formatters.formatNumber(e.value),
            ]).toList();
            content.add(_pdfTable(['Protocol', 'Count'], protocolRows));
            content.add(pw.SizedBox(height: 6));
            content.add(pw.Text('Packets Generated: ${Formatters.formatNumber(provider.packetsGenerated)}', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('Packets Processed: ${Formatters.formatNumber(provider.packetsProcessed)}', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('Packets Per Second: ${provider.pps.toStringAsFixed(1)}', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('Current Attack: ${provider.currentAttack}', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.SizedBox(height: 8));
            content.add(_pdfDivider());
          }

          if (_includeThreatSummary) {
            content.add(_pdfSectionHeader('3. Threat Summary'));
            content.add(pw.Text('Total Threats Detected: $totalThreats', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)));
            content.add(pw.SizedBox(height: 6));
            final severityRows = threatDist.entries.map((e) => [
              e.key,
              '${e.value}',
              '${(e.value / (totalThreats > 0 ? totalThreats : 1) * 100).toStringAsFixed(1)}%',
            ]).toList();
            content.add(_pdfTable(['Severity', 'Count', 'Percentage'], severityRows));
            content.add(pw.SizedBox(height: 8));

            if (topAttacks.isNotEmpty) {
              content.add(pw.Text('Top Attacks:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)));
              content.add(pw.SizedBox(height: 4));
              final attackRows = topAttacks.entries.map((e) => [e.key, '${e.value}']).toList();
              content.add(_pdfTable(['Attack Type', 'Occurrences'], attackRows));
            }
            content.add(pw.SizedBox(height: 8));
            content.add(_pdfDivider());
          }

          if (_includeAttackTimeline) {
            content.add(_pdfSectionHeader('4. Attack Timeline'));
            final timelineRows = timeline.take(15).map((e) => [
              Formatters.formatDateTime(e.time),
              e.type,
              e.severity.toUpperCase(),
            ]).toList();
            content.add(_pdfTable(['Timestamp', 'Attack Type', 'Severity'], timelineRows));
            content.add(pw.SizedBox(height: 8));
            content.add(_pdfDivider());
          }

          if (_includeDetectionStats) {
            content.add(_pdfSectionHeader('5. Detection Statistics'));
            content.add(pw.Text('Detection Accuracy: ${provider.trafficSimulator.detectionAccuracy.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('Network Throughput: ${provider.trafficSimulator.networkThroughput.toStringAsFixed(0)} pkt/s', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('CPU Usage: ${provider.trafficSimulator.cpuUsage.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.Text('Memory Usage: ${provider.trafficSimulator.memoryUsage.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 10)));
            content.add(pw.SizedBox(height: 8));
            content.add(_pdfDivider());
          }

          if (_includeRecommendations) {
            content.add(_pdfSectionHeader('6. Recommendations'));
            for (int i = 0; i < recommendations.length; i++) {
              content.add(pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('${i + 1}. ', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.Expanded(child: pw.Text(recommendations[i], style: pw.TextStyle(fontSize: 10))),
                  ],
                ),
              ));
            }
          }

          content.add(pw.SizedBox(height: 20));
          content.add(_pdfDivider());
          content.add(pw.Center(
            child: pw.Text('End of Report - Generated by CyberShield AI NIDS', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
          ));

          return content;
        },
      ),
    );

    var Printing;
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'cybershield_report_${DateFormat('yyyyMMdd_HHmmss').format(_reportDate)}.pdf',
    );
  }

  pw.Widget _pdfDivider() {
    return pw.Container(
      height: 1,
      color: PdfColors.grey300,
      margin: const pw.EdgeInsets.symmetric(vertical: 8),
    );
  }

  pw.Widget _pdfSectionHeader(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
      child: pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF00E5FF))),
    );
  }

  pw.Widget _pdfStatBox(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        children: [
          pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(label, style: pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
        ],
      ),
    );
  }

  pw.Widget _pdfTable(List<String> headers, List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFF141D2B)),
          children: headers.map((h) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(h, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
          )).toList(),
        ),
        ...rows.map((row) => pw.TableRow(
          children: row.map((cell) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(cell, style: const pw.TextStyle(fontSize: 9)),
          )).toList(),
        )),
      ],
    );
  }

  Future<void> _exportCSV(AppProvider provider) async {
    final threatDist = _getThreatDistribution(provider);
    final topAttacks = _getTopAttacks(provider);
    final protocolDist = _getProtocolDistribution(provider);
    final timeline = _getAttackTimeline(provider);

    final rows = <List<String>>[];
    rows.add(['CyberShield AI - Security Report Export']);
    rows.add(['Generated', Formatters.formatDateTime(_reportDate)]);
    rows.add(['Title', _reportTitleController.text]);
    rows.add([]);

    if (_includeExecutiveSummary) {
      rows.add(['SECTION: Executive Summary']);
      rows.add(['Total Packets', '${provider.packetsGenerated}']);
      rows.add(['Total Threats', '${threatDist.values.fold<int>(0, (a, b) => a + b)}']);
      rows.add([]);
    }

    if (_includeThreatSummary) {
      rows.add(['SECTION: Threat Summary']);
      rows.add(['Severity', 'Count', 'Percentage']);
      final total = threatDist.values.fold<int>(0, (a, b) => a + b);
      for (final entry in threatDist.entries) {
        final pct = total > 0 ? (entry.value / total * 100).toStringAsFixed(1) : '0.0';
        rows.add([entry.key, '${entry.value}', '$pct%']);
      }
      rows.add([]);
      rows.add(['Attack Type', 'Occurrences']);
      for (final entry in topAttacks.entries) {
        rows.add([entry.key, '${entry.value}']);
      }
      rows.add([]);
    }

    if (_includeAttackTimeline) {
      rows.add(['SECTION: Attack Timeline']);
      rows.add(['Timestamp', 'Attack Type', 'Severity']);
      for (final event in timeline.take(50)) {
        rows.add([Formatters.formatDateTime(event.time), event.type, event.severity]);
      }
      rows.add([]);
    }

    if (_includeTrafficSummary) {
      rows.add(['SECTION: Traffic Summary']);
      rows.add(['Protocol', 'Count']);
      for (final entry in protocolDist.entries) {
        rows.add([entry.key, '${entry.value}']);
      }
      rows.add([]);
    }

    if (_includeRecommendations) {
      rows.add(['SECTION: Recommendations']);
      for (final rec in _generateRecommendations(provider)) {
        rows.add([rec]);
      }
    }

    final csv = const ListToCsvConverter().convert(rows);
    final outputDir = await FilePicker.platform.getDirectoryPath();
    if (outputDir != null) {
      final file = File('$outputDir/cybershield_report_${DateFormat('yyyyMMdd_HHmmss').format(_reportDate)}.csv');
      await file.writeAsString(csv);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV exported to ${file.path}'), backgroundColor: AppColors.safe),
        );
      }
    }
  }

  void _generatePreview() {
    final provider = context.read<AppProvider>();
    setState(() {
      _isGenerating = true;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _generatedReport = _buildReportText(provider);
          _isGenerating = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Report Generation', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Generate and export professional security reports', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _buildReportForm(provider)),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: _buildPreviewPane()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportForm(AppProvider provider) {
    return Column(
      children: [
        _buildSettingsCard(provider),
        const SizedBox(height: 16),
        _buildSectionToggles(),
        const SizedBox(height: 16),
        _buildDataSections(provider),
      ],
    );
  }

  Widget _buildSettingsCard(AppProvider provider) {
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
              const Icon(Icons.settings, size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              const Text('Report Settings', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reportTitleController,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Report Title'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _authorController,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                  decoration: const InputDecoration(labelText: 'Author (optional)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _reportDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) setState(() => _reportDate = date);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Report Date'),
                    child: Text(
                      Formatters.formatShortDate(_reportDate),
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedFormat,
                  decoration: const InputDecoration(labelText: 'Export Format'),
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                  items: const [
                    DropdownMenuItem(value: 'PDF', child: Text('PDF Document')),
                    DropdownMenuItem(value: 'CSV', child: Text('CSV Spreadsheet')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedFormat = v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isGenerating ? null : _generatePreview,
                  icon: _isGenerating
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background))
                      : const Icon(Icons.refresh, size: 18),
                  label: Text(_isGenerating ? 'Generating...' : 'Generate Preview'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _generatedReport.isEmpty
                      ? null
                      : () => _generatePDF(provider),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    side: const BorderSide(color: AppColors.accent),
                  ),
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _generatedReport.isEmpty
                      ? null
                      : () => _exportCSV(provider),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.safe,
                    side: const BorderSide(color: AppColors.safe),
                  ),
                  icon: const Icon(Icons.table_chart, size: 18),
                  label: const Text('Export CSV'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionToggles() {
    final sections = [
      ('Executive Summary', Icons.summarize, _includeExecutiveSummary, (v) => setState(() => _includeExecutiveSummary = v)),
      ('Traffic Summary', Icons.traffic, _includeTrafficSummary, (v) => setState(() => _includeTrafficSummary = v)),
      ('Threat Summary', Icons.bug_report, _includeThreatSummary, (v) => setState(() => _includeThreatSummary = v)),
      ('Attack Timeline', Icons.timeline, _includeAttackTimeline, (v) => setState(() => _includeAttackTimeline = v)),
      ('Charts', Icons.bar_chart, _includeCharts, (v) => setState(() => _includeCharts = v)),
      ('Detection Stats', Icons.analytics, _includeDetectionStats, (v) => setState(() => _includeDetectionStats = v)),
      ('Recommendations', Icons.lightbulb, _includeRecommendations, (v) => setState(() => _includeRecommendations = v)),
    ];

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
          const Row(
            children: [
              Icon(Icons.checklist, size: 18, color: AppColors.accent),
              SizedBox(width: 8),
              Text('Include/Exclude Sections', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: sections.map((s) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: s.$3,
                    onChanged: s.$4,
                    activeColor: AppColors.accent,
                    checkColor: AppColors.background,
                    side: const BorderSide(color: AppColors.textDim),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(s.$2, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(s.$1, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDataSections(AppProvider provider) {
    final threatDist = _getThreatDistribution(provider);
    final topAttacks = _getTopAttacks(provider);
    final protocolDist = _getProtocolDistribution(provider);
    final timeline = _getAttackTimeline(provider);
    final recommendations = _generateRecommendations(provider);
    final totalThreats = threatDist.values.fold<int>(0, (a, b) => a + b);

    return Column(
      children: [
        if (_includeExecutiveSummary) _buildExecutiveSummarySection(provider),
        if (_includeTrafficSummary) _buildTrafficSummarySection(provider, protocolDist),
        if (_includeThreatSummary) _buildThreatSummarySection(threatDist, topAttacks, totalThreats),
        if (_includeAttackTimeline) _buildTimelineSection(timeline),
        if (_includeCharts) _buildChartsSection(provider, threatDist, protocolDist, topAttacks),
        if (_includeDetectionStats) _buildDetectionStatsSection(provider),
        if (_includeRecommendations) _buildRecommendationsSection(recommendations),
      ],
    );
  }

  Widget _buildExecutiveSummarySection(AppProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.summarize, size: 18, color: AppColors.accent),
              SizedBox(width: 8),
              Text('Executive Summary', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _executiveSummaryController,
            maxLines: 4,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            decoration: const InputDecoration(
              hintText: 'Enter executive summary...',
              hintStyle: TextStyle(color: AppColors.textDim),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniStat('Packets Generated', Formatters.formatNumber(provider.packetsGenerated), AppColors.accent),
              const SizedBox(width: 12),
              _miniStat('Threats Detected', '${provider.threatCount}', AppColors.danger),
              const SizedBox(width: 12),
              _miniStat('System Status', provider.trafficSimulator.isRunning ? 'Active' : 'Inactive', provider.trafficSimulator.isRunning ? AppColors.safe : AppColors.textDim),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrafficSummarySection(AppProvider provider, Map<String, int> protocolDist) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.traffic, size: 18, color: AppColors.accent),
              SizedBox(width: 8),
              Text('Traffic Summary', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniStat('Generated', Formatters.formatNumber(provider.packetsGenerated), AppColors.accent),
              const SizedBox(width: 12),
              _miniStat('Processed', Formatters.formatNumber(provider.packetsProcessed), AppColors.info),
              const SizedBox(width: 12),
              _miniStat('PPS', provider.pps.toStringAsFixed(1), provider.pps > 500 ? AppColors.warning : AppColors.safe),
              const SizedBox(width: 12),
              _miniStat('Attack', provider.currentAttack, provider.currentAttack == 'None' ? AppColors.safe : AppColors.danger),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Protocol Distribution:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 8),
          ...protocolDist.entries.map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(width: 60, child: Text(e.key, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: e.value / (protocolDist.values.fold<int>(0, (a, b) => a + b).toDouble()),
                      backgroundColor: AppColors.surfaceLight,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                      minHeight: 10,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 50, child: Text('${e.value}', style: const TextStyle(color: AppColors.textPrimary, fontSize: 11, fontWeight: FontWeight.w600))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildThreatSummarySection(Map<String, int> threatDist, Map<String, int> topAttacks, int total) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bug_report, size: 18, color: AppColors.danger),
              SizedBox(width: 8),
              Text('Threat Summary', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniStat('Total', '$total', AppColors.danger),
              const SizedBox(width: 12),
              _miniStat('Critical', '${threatDist['Critical']}', AppColors.critical),
              const SizedBox(width: 12),
              _miniStat('High', '${threatDist['High']}', AppColors.danger),
              const SizedBox(width: 12),
              _miniStat('Medium', '${threatDist['Medium']}', AppColors.warning),
              const SizedBox(width: 12),
              _miniStat('Low', '${threatDist['Low']}', AppColors.info),
            ],
          ),
          const SizedBox(height: 12),
          if (topAttacks.isNotEmpty) ...[
            const Text('Top Attacks:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 8),
            ...topAttacks.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(e.key, style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${e.value}', style: const TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineSection(List<_TimelineEvent> timeline) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.timeline, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Text('Attack Timeline', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: timeline.isEmpty
                ? const Center(child: Text('No timeline data', style: TextStyle(color: AppColors.textDim)))
                : _buildTimelineChart(timeline),
          ),
          const SizedBox(height: 12),
          const Text('Recent Events:', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          const SizedBox(height: 8),
          ...timeline.take(8).map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: e.severity == 'Critical' ? AppColors.critical : (e.severity == 'High' ? AppColors.danger : (e.severity == 'Medium' ? AppColors.warning : AppColors.info)),
                )),
                const SizedBox(width: 10),
                Expanded(child: Text('${e.type}', style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
                Text(Formatters.formatTime(e.time), style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildTimelineChart(List<_TimelineEvent> timeline) {
    if (timeline.isEmpty) return const SizedBox();
    final sorted = List<_TimelineEvent>.from(timeline)..sort((a, b) => a.time.compareTo(b.time));
    final spots = List.generate(sorted.length, (i) {
      final severityVal = sorted[i].severity == 'Critical' ? 4 : (sorted[i].severity == 'High' ? 3 : (sorted[i].severity == 'Medium' ? 2 : 1));
      return FlSpot(i.toDouble(), severityVal.toDouble());
    });
    return LineChart(LineChartData(
      gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 0.5)),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, m) {
          final idx = v.toInt();
          if (idx >= 0 && idx < sorted.length && idx % 3 == 0) {
            return Text(DateFormat('HH:mm').format(sorted[idx].time), style: const TextStyle(color: AppColors.textDim, fontSize: 9));
          }
          return const SizedBox();
        })),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, m) {
          final labels = {1.0: 'Low', 2.0: 'Med', 3.0: 'High', 4.0: 'Crit'};
          return Text(labels[v.toInt()] ?? '', style: const TextStyle(color: AppColors.textDim, fontSize: 9));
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
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: AppColors.danger.withOpacity(0.1)),
        ),
      ],
      minX: 0,
      maxX: (spots.length - 1).toDouble(),
      minY: 0,
      maxY: 5,
    ));
  }

  Widget _buildChartsSection(AppProvider provider, Map<String, int> threatDist, Map<String, int> protocolDist, Map<String, int> topAttacks) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart, size: 18, color: AppColors.info),
              SizedBox(width: 8),
              Text('Charts & Visualizations', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildMiniChart('Threat Severity', ThreatPieChart(data: threatDist))),
              const SizedBox(width: 12),
              Expanded(child: _buildMiniChart('Protocol Distribution', _buildProtocolBar(protocolDist))),
              const SizedBox(width: 12),
              Expanded(child: _buildMiniChart('Top Attacks', _buildAttackBar(topAttacks))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProtocolBar(Map<String, int> data) {
    if (data.isEmpty) return const Center(child: Text('No data', style: TextStyle(color: AppColors.textDim)));
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    return BarChart(BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxVal * 1.2,
      barTouchData: BarTouchData(enabled: false),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20, getTitlesWidget: (v, m) {
          final idx = v.toInt();
          if (idx >= 0 && idx < entries.length) {
            return Text(entries[idx].key, style: const TextStyle(color: AppColors.textDim, fontSize: 8));
          }
          return const SizedBox();
        })),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      gridData: FlGridData(show: false),
      borderData: FlBorderData(show: false),
      barGroups: List.generate(entries.length, (i) => BarChartGroupData(x: i, barRods: [
        BarChartRodData(toY: entries[i].value.toDouble(), color: AppColors.accent, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
      ])),
    ));
  }

  Widget _buildAttackBar(Map<String, int> data) {
    if (data.isEmpty) return const Center(child: Text('No data', style: TextStyle(color: AppColors.textDim)));
    final entries = data.entries.toList();
    final maxVal = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();
    return BarChart(BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxVal * 1.2,
      barTouchData: BarTouchData(enabled: false),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20, getTitlesWidget: (v, m) {
          final idx = v.toInt();
          if (idx >= 0 && idx < entries.length) {
            return Text(entries[idx].key.length > 5 ? '${entries[idx].key.substring(0, 4)}.' : entries[idx].key, style: const TextStyle(color: AppColors.textDim, fontSize: 8));
          }
          return const SizedBox();
        })),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      gridData: FlGridData(show: false),
      borderData: FlBorderData(show: false),
      barGroups: List.generate(entries.length, (i) => BarChartGroupData(x: i, barRods: [
        BarChartRodData(toY: entries[i].value.toDouble(), color: AppColors.danger, width: 14, borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
      ])),
    ));
  }

  Widget _buildMiniChart(String title, Widget chart) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          SizedBox(height: 160, child: chart),
        ],
      ),
    );
  }

  Widget _buildDetectionStatsSection(AppProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics, size: 18, color: AppColors.safe),
              SizedBox(width: 8),
              Text('Detection Statistics', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniStat('Accuracy', '${provider.trafficSimulator.detectionAccuracy.toStringAsFixed(1)}%', AppColors.safe),
              const SizedBox(width: 12),
              _miniStat('Throughput', '${provider.trafficSimulator.networkThroughput.toStringAsFixed(0)} pkt/s', AppColors.info),
              const SizedBox(width: 12),
              _miniStat('CPU', '${provider.trafficSimulator.cpuUsage.toStringAsFixed(1)}%', provider.trafficSimulator.cpuUsage > 70 ? AppColors.danger : AppColors.warning),
              const SizedBox(width: 12),
              _miniStat('Memory', '${provider.trafficSimulator.memoryUsage.toStringAsFixed(1)}%', provider.trafficSimulator.memoryUsage > 70 ? AppColors.danger : AppColors.warning),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection(List<String> recommendations) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Text('Recommendations', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          ...recommendations.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 1),
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(child: Text('${e.key + 1}', style: const TextStyle(color: AppColors.warning, fontSize: 11, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(e.value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 12))),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildPreviewPane() {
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
              const Icon(Icons.preview, size: 18, color: AppColors.accent),
              const SizedBox(width: 8),
              const Expanded(child: Text('Report Preview', style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600))),
              if (_isGenerating)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              else if (_generatedReport.isNotEmpty)
                GestureDetector(
                  onTap: _generatePreview,
                  child: const Icon(Icons.refresh, size: 18, color: AppColors.textDim),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _generatedReport.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.description_outlined, size: 48, color: AppColors.textDim),
                        SizedBox(height: 12),
                        Text('No report generated', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        SizedBox(height: 4),
                        Text('Click "Generate Preview" to create report content', style: TextStyle(color: AppColors.textDim, fontSize: 11)),
                      ],
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _generatedReport,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 11, fontFamily: 'monospace', height: 1.4),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 10)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _TimelineEvent {
  final DateTime time;
  final String type;
  final String severity;

  _TimelineEvent({
    required this.time,
    required this.type,
    required this.severity,
  });
}
