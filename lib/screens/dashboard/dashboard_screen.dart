import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';
import '../../core/simulator/traffic_simulator.dart';
import '../../core/models/alert_model.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final sim = provider.trafficSimulator;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopStats(context, provider, sim),
          const SizedBox(height: 24),
          _buildRecentAlerts(context, provider),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildTopThreats(context, provider)),
              const SizedBox(width: 20),
              Expanded(child: _buildRecentEvents(context, provider)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopStats(BuildContext context, AppProvider provider, TrafficSimulator sim) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1000 ? 5 : (constraints.maxWidth > 700 ? 4 : 2);
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.2,
          children: [
            StatCard(
              title: 'System Status',
              value: sim.isRunning ? 'ACTIVE' : 'IDLE',
              icon: Icons.power_settings_new,
              color: sim.isRunning ? AppColors.safe : AppColors.textDim,
              trailing: StatusIndicator(
                active: sim.isRunning,
                label: '',
                activeColor: sim.isRunning ? AppColors.safe : null,
              ),
            ),
            StatCard(
              title: 'Simulation Status',
              value: sim.isPaused ? 'PAUSED' : (sim.isRunning ? 'RUNNING' : 'STOPPED'),
              icon: sim.isPaused ? Icons.pause_circle : (sim.isRunning ? Icons.play_circle : Icons.stop_circle),
              color: sim.isPaused ? AppColors.warning : (sim.isRunning ? AppColors.safe : AppColors.textDim),
            ),
            StatCard(
              title: 'Packets Generated',
              value: Formatters.formatNumber(provider.packetsGenerated),
              icon: Icons.call_made,
              color: AppColors.accent,
            ),
            StatCard(
              title: 'Packets Processed',
              value: Formatters.formatNumber(provider.packetsProcessed),
              icon: Icons.call_received,
              color: AppColors.info,
            ),
            StatCard(
              title: 'Packets Per Second',
              value: '${provider.pps.toStringAsFixed(1)}',
              icon: Icons.speed,
              color: provider.pps > 500 ? AppColors.warning : AppColors.accent,
            ),
            StatCard(
              title: 'Current Attack',
              value: provider.currentAttack,
              icon: Icons.security,
              color: provider.currentAttack == 'None' ? AppColors.safe : AppColors.danger,
              subtitle: provider.currentAttack == 'None' ? 'Normal traffic' : 'Active threat',
            ),
            StatCard(
              title: 'Threat Severity',
              value: provider.threatSeverity,
              icon: Icons.warning_amber,
              color: provider.threatSeverity == 'Critical'
                  ? AppColors.critical
                  : (provider.threatSeverity == 'High' ? AppColors.danger : AppColors.safe),
              trailing: SeverityBadge(severity: provider.threatSeverity, fontSize: 10),
            ),
            StatCard(
              title: 'Threat Count',
              value: Formatters.formatNumber(provider.threatCount),
              icon: Icons.bug_report,
              color: provider.threatCount > 0 ? AppColors.danger : AppColors.safe,
            ),
            StatCard(
              title: 'Critical Alerts',
              value: Formatters.formatNumber(provider.criticalCount),
              icon: Icons.report,
              color: provider.criticalCount > 0 ? AppColors.critical : AppColors.safe,
            ),
            StatCard(
              title: 'CPU Usage',
              value: '${sim.cpuUsage.toStringAsFixed(1)}%',
              icon: Icons.memory,
              color: sim.cpuUsage > 70 ? AppColors.danger : (sim.cpuUsage > 40 ? AppColors.warning : AppColors.safe),
            ),
            StatCard(
              title: 'Memory Usage',
              value: '${sim.memoryUsage.toStringAsFixed(1)}%',
              icon: Icons.storage,
              color: sim.memoryUsage > 70 ? AppColors.danger : (sim.memoryUsage > 40 ? AppColors.warning : AppColors.safe),
            ),
            StatCard(
              title: 'Network Throughput',
              value: '${sim.networkThroughput.toStringAsFixed(0)} pkt/s',
              icon: Icons.network_check,
              color: AppColors.info,
            ),
            StatCard(
              title: 'Detection Accuracy',
              value: '${sim.detectionAccuracy.toStringAsFixed(1)}%',
              icon: Icons.verified,
              color: sim.detectionAccuracy > 98 ? AppColors.safe : AppColors.warning,
            ),
            StatCard(
              title: 'Last Detection',
              value: provider.lastDetectionTime != null
                  ? Formatters.formatTime(provider.lastDetectionTime!)
                  : '--:--:--',
              icon: Icons.schedule,
              color: provider.lastDetectionTime != null ? AppColors.accent : AppColors.textDim,
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecentAlerts(BuildContext context, AppProvider provider) {
    final alerts = provider.alertService.getRecentAlerts(8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recent Alerts',
          subtitle: '${provider.alertService.unacknowledgedCount} unacknowledged',
          trailing: alerts.isNotEmpty
              ? TextButton(
                  onPressed: () => provider.alertService.acknowledgeAll(),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: const Text('Acknowledge All', style: TextStyle(color: AppColors.accent, fontSize: 12)),
                )
              : null,
        ),
        if (alerts.isEmpty)
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline, size: 48, color: AppColors.safe),
                  SizedBox(height: 12),
                  Text('No alerts', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  SizedBox(height: 4),
                  Text('All systems operating normally', style: TextStyle(color: AppColors.textDim, fontSize: 12)),
                ],
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: alerts.length,
              separatorBuilder: (_, __) => const Divider(color: AppColors.dividerColor, height: 1),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                return _AlertListTile(alert: alert);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildTopThreats(BuildContext context, AppProvider provider) {
    final alerts = provider.alertService.alerts;
    final Map<String, int> threatCounts = {};
    for (final a in alerts) {
      threatCounts[a.attackType] = (threatCounts[a.attackType] ?? 0) + 1;
    }
    final sorted = threatCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topThreats = sorted.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Top Threats', subtitle: 'By attack type frequency'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: topThreats.isEmpty
              ? const Column(
                  children: [
                    SizedBox(height: 20),
                    Icon(Icons.shield, size: 36, color: AppColors.safe),
                    SizedBox(height: 8),
                    Text('No threats detected', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    SizedBox(height: 20),
                  ],
                )
              : Column(
                  children: topThreats.map((e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(e.key, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${e.value}',
                            style: const TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildRecentEvents(BuildContext context, AppProvider provider) {
    final alerts = provider.alertService.getRecentAlerts(10);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Recent Events', subtitle: 'Latest detection timeline'),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: alerts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.timeline, size: 36, color: AppColors.textDim),
                        SizedBox(height: 8),
                        Text('No events recorded', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: alerts.length,
                  separatorBuilder: (_, __) => const Divider(color: AppColors.dividerColor, height: 1),
                  itemBuilder: (context, index) {
                    final alert = alerts[index];
                    return _EventTile(alert: alert);
                  },
                ),
        ),
      ],
    );
  }
}

class _AlertListTile extends StatelessWidget {
  final AlertModel alert;

  const _AlertListTile({required this.alert});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: SeverityBadge(severity: alert.severity, fontSize: 9),
      title: Text(
        alert.attackType,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${alert.sourceIP}:${alert.sourcePort} \u2192 ${alert.destinationIP}:${alert.destinationPort}',
        style: const TextStyle(color: AppColors.textDim, fontSize: 11),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            Formatters.formatTime(alert.timestamp),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
          if (alert.acknowledged)
            const Text(
              'Acknowledged',
              style: TextStyle(color: AppColors.safe, fontSize: 10),
            ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  final AlertModel alert;

  const _EventTile({required this.alert});

  Color _eventColor() {
    switch (alert.severity.toLowerCase()) {
      case 'critical':
        return AppColors.critical;
      case 'high':
        return AppColors.danger;
      case 'medium':
        return AppColors.warning;
      case 'low':
        return AppColors.info;
      default:
        return AppColors.safe;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _eventColor(),
              boxShadow: [
                BoxShadow(color: _eventColor().withOpacity(0.4), blurRadius: 4, spreadRadius: 1),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        alert.attackType,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ),
                    Text(
                      Formatters.formatTime(alert.timestamp),
                      style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  alert.description,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      alert.protocol,
                      style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${alert.sourceIP} \u2192 ${alert.destinationIP}',
                      style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
