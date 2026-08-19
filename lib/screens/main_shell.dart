import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../routes/app_routes.dart';
import 'dashboard/dashboard_screen.dart';
import 'traffic/traffic_monitor_screen.dart';
import 'packet/packet_inspector_screen.dart';
import 'attacks/attack_simulator_screen.dart';
import 'detection/detection_engine_screen.dart';
import 'logs/threat_logs_screen.dart';
import 'analytics/analytics_screen.dart';
import 'reports/reports_screen.dart';
import 'settings/settings_screen.dart';
import 'help/help_screen.dart';
import 'about/about_screen.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;
  bool _sidebarCollapsed = false;

  final List<Widget> _screens = const [
    DashboardScreen(),
    TrafficMonitorScreen(),
    PacketInspectorScreen(),
    AttackSimulatorScreen(),
    DetectionEngineScreen(),
    ThreatLogsScreen(),
    AnalyticsScreen(),
    ReportsScreen(),
    SettingsScreen(),
    HelpScreen(),
    AboutScreen(),
  ];

  final List<_SidebarItem> _menuItems = [
    _SidebarItem(Icons.dashboard, 'Dashboard', 'Overview'),
    _SidebarItem(Icons.traffic, 'Traffic Monitor', 'Live traffic'),
    _SidebarItem(Icons.inventory_2, 'Packet Inspector', 'Deep packet view'),
    _SidebarItem(Icons.security, 'Attack Simulator', 'Simulate attacks'),
    _SidebarItem(Icons.radar, 'Detection Engine', 'Rules & AI'),
    _SidebarItem(Icons.receipt_long, 'Threat Logs', 'All events'),
    _SidebarItem(Icons.analytics, 'Analytics', 'Charts & stats'),
    _SidebarItem(Icons.description, 'Reports', 'Export reports'),
    _SidebarItem(Icons.settings, 'Settings', 'Configuration'),
    _SidebarItem(Icons.help, 'Help', 'Documentation'),
    _SidebarItem(Icons.info, 'About', 'Version info'),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(provider),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(provider),
                if (provider.alertBannerVisible && provider.latestAlert != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: AlertBannerWidget(
                      alert: provider.latestAlert!,
                      onDismiss: () => provider.dismissAlertBanner(),
                    ),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _screens,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(AppProvider provider) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _sidebarCollapsed ? 60 : 240,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(_sidebarCollapsed ? 8 : 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield, color: AppColors.accent, size: _sidebarCollapsed ? 24 : 28),
                if (!_sidebarCollapsed) ...[
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CyberShield', style: TextStyle(color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      Text('AI NIDS', style: TextStyle(color: AppColors.textDim, fontSize: 10, letterSpacing: 2)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _menuItems.length,
              itemBuilder: (context, index) {
                final item = _menuItems[index];
                final isSelected = _currentIndex == index;
                return _SidebarItemWidget(
                  item: item,
                  isSelected: isSelected,
                  collapsed: _sidebarCollapsed,
                  onTap: () {
                    setState(() => _currentIndex = index);
                  },
                );
              },
            ),
          ),
          _buildSidebarFooter(),
        ],
      ),
    );
  }

  Widget _buildSidebarFooter() {
    return Container(
      padding: EdgeInsets.all(_sidebarCollapsed ? 8 : 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: InkWell(
        onTap: () {
          setState(() => _sidebarCollapsed = !_sidebarCollapsed);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _sidebarCollapsed ? Icons.chevron_right : Icons.chevron_left,
              color: AppColors.textDim,
              size: 20,
            ),
            if (!_sidebarCollapsed) ...[
              const SizedBox(width: 8),
              const Text('Collapse', style: TextStyle(color: AppColors.textDim, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AppProvider provider) {
    return Container(
      height: 44,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: DragToMoveArea(
        child: Row(
          children: [
            const SizedBox(width: 12),
            StatusDot(active: provider.trafficSimulator.isRunning, label: provider.trafficSimulator.isRunning ? 'Running' : 'Stopped'),
            const SizedBox(width: 20),
            _StatLabel(icon: Icons.speed, label: '${provider.packetsGenerated}', color: AppColors.accent),
            const SizedBox(width: 16),
            _StatLabel(icon: Icons.warning_amber, label: '${provider.threatCount}', color: AppColors.danger),
            const SizedBox(width: 16),
            _StatLabel(icon: Icons.network_check, label: '${provider.pps.toStringAsFixed(0)} pps', color: AppColors.safe),
            const Spacer(),
            Text(provider.username, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.logout, size: 16, color: AppColors.textDim),
              onPressed: () async {
                await provider.logout();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                }
              },
              tooltip: 'Logout',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
            const SizedBox(width: 4),
            _WindowButton(
              icon: Icons.minimize,
              tooltip: 'Minimize',
              onTap: () => windowManager.minimize(),
            ),
            _WindowButton(
              icon: Icons.crop_square,
              tooltip: 'Maximize',
              onTap: () async {
                if (await windowManager.isMaximized()) {
                  windowManager.unmaximize();
                } else {
                  windowManager.maximize();
                }
              },
            ),
            _WindowButton(
              icon: Icons.close,
              tooltip: 'Close',
              onTap: () => windowManager.close(),
              isClose: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem {
  final IconData icon;
  final String title;
  final String subtitle;
  _SidebarItem(this.icon, this.title, this.subtitle);
}

class _SidebarItemWidget extends StatelessWidget {
  final _SidebarItem item;
  final bool isSelected;
  final bool collapsed;
  final VoidCallback onTap;

  const _SidebarItemWidget({
    required this.item,
    required this.isSelected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.accent.withOpacity(0.1) : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 10, vertical: 10),
          child: Row(
            mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(item.icon, size: 20, color: isSelected ? AppColors.accent : AppColors.textDim),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          color: isSelected ? AppColors.accent : AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      Text(item.subtitle, style: const TextStyle(color: AppColors.textDim, fontSize: 10)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  final bool active;
  final String label;

  const StatusDot({super.key, required this.active, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.safe : AppColors.textDim,
            boxShadow: active ? [BoxShadow(color: AppColors.safe.withOpacity(0.5), blurRadius: 6, spreadRadius: 1)] : [],
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }
}

class _StatLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatLabel({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _WindowButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isClose;

  const _WindowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isClose = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: HoverButton(
        onTap: onTap,
        builder: (isHovered) {
          Color bg;
          Color fg;
          if (isClose && isHovered) {
            bg = AppColors.danger;
            fg = Colors.white;
          } else if (isClose) {
            bg = Colors.transparent;
            fg = AppColors.textDim;
          } else if (isHovered) {
            bg = AppColors.cardBorder;
            fg = AppColors.textPrimary;
          } else {
            bg = Colors.transparent;
            fg = AppColors.textDim;
          }
          return Container(
            color: bg,
            child: Icon(icon, size: 16, color: fg),
          );
        },
      ),
    );
  }
}

class HoverButton extends StatefulWidget {
  final Widget Function(bool isHovered) builder;
  final VoidCallback onTap;

  const HoverButton({super.key, required this.builder, required this.onTap});

  @override
  State<HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<HoverButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: widget.builder(_isHovered),
      ),
    );
  }
}

class AlertBannerWidget extends StatelessWidget {
  final dynamic alert;
  final VoidCallback onDismiss;

  const AlertBannerWidget({super.key, required this.alert, required this.onDismiss});

  Color get _bgColor {
    switch (alert.severity?.toLowerCase() ?? 'medium') {
      case 'critical': return AppColors.critical;
      case 'high': return AppColors.danger;
      case 'medium': return AppColors.warning;
      default: return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _bgColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _bgColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: _bgColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${alert.severity?.toUpperCase() ?? 'ALERT'}: ${alert.attackType ?? 'Threat Detected'}',
                    style: TextStyle(color: _bgColor, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(alert.description ?? '', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16, color: AppColors.textDim),
            onPressed: onDismiss,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
