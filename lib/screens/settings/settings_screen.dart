import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/app_provider.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _simulationSpeed;
  late int _packetRate;
  late double _alarmVolume;
  late bool _notificationsEnabled;
  late bool _autoSaveEnabled;
  late String _exportPath;
  late bool _isDarkMode;
  String _language = 'English';
  int _sessionTimeoutMinutes = 30;
  double _confidenceThreshold = 0.85;
  double _attackThreshold = 0.6;
  bool _databaseResetting = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _simulationSpeed = provider.simulationSpeed;
    _packetRate = provider.packetRate;
    _alarmVolume = provider.alarmVolume;
    _notificationsEnabled = provider.notificationsEnabled;
    _autoSaveEnabled = provider.autoSaveEnabled;
    _exportPath = provider.exportPath;
    _isDarkMode = provider.isDarkMode;
  }

  Future<void> _saveSettings() async {
    final provider = context.read<AppProvider>();
    await provider.updateSettings(
      simulationSpeed: _simulationSpeed,
      packetRate: _packetRate,
      alarmVolume: _alarmVolume,
      notificationsEnabled: _notificationsEnabled,
      autoSaveEnabled: _autoSaveEnabled,
      exportPath: _exportPath,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved successfully'), backgroundColor: AppColors.safe),
      );
    }
  }

  Future<void> _resetDatabase() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset Database', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'This will permanently delete all packets, alerts, and threat logs. This action cannot be undone.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _databaseResetting = true);
      await context.read<AppProvider>().resetDatabase();
      setState(() => _databaseResetting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database reset successfully'), backgroundColor: AppColors.safe),
        );
      }
    }
  }

  Future<void> _pickExportPath() async {
    final path = await FilePicker.platform.getDirectoryPath();
    if (path != null) {
      setState(() => _exportPath = path);
      final provider = context.read<AppProvider>();
      await provider.updateSettings(exportPath: path);
    }
  }

  String _getDatabaseSize() {
    return '~2.4 MB';
  }

  @override
  void dispose() {
    _saveSettings();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Settings', style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('Configure application behavior and preferences', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 20),
          _buildSimulationSection(),
          const SizedBox(height: 16),
          _buildDetectionSection(),
          const SizedBox(height: 16),
          _buildAlertsSection(),
          const SizedBox(height: 16),
          _buildThemeSection(),
          const SizedBox(height: 16),
          _buildDatabaseSection(),
          const SizedBox(height: 16),
          _buildExportSection(),
          const SizedBox(height: 16),
          _buildGeneralSection(),
          const SizedBox(height: 24),
          Center(
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Save All Settings'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSimulationSection() {
    return _SettingsCard(
      icon: Icons.speed,
      title: 'Simulation',
      description: 'Configure traffic simulation parameters',
      children: [
        _buildSliderSetting(
          label: 'Simulation Speed',
          description: 'Controls how fast the simulation processes packets',
          value: _simulationSpeed.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          displayValue: '${_simulationSpeed}x',
          onChanged: (v) => setState(() => _simulationSpeed = v.round()),
        ),
        const SizedBox(height: 16),
        _buildSliderSetting(
          label: 'Packets Per Second',
          description: 'Number of packets generated per second during simulation',
          value: _packetRate.toDouble(),
          min: 10,
          max: 1000,
          divisions: 99,
          displayValue: '$_packetRate pps',
          onChanged: (v) => setState(() => _packetRate = v.round()),
        ),
      ],
    );
  }

  Widget _buildDetectionSection() {
    return _SettingsCard(
      icon: Icons.radar,
      title: 'Detection',
      description: 'Fine-tune threat detection parameters',
      children: [
        _buildSliderSetting(
          label: 'Attack Threshold',
          description: 'Minimum score to classify traffic as an attack (lower = more sensitive)',
          value: _attackThreshold,
          min: 0.1,
          max: 1.0,
          divisions: 9,
          displayValue: _attackThreshold.toStringAsFixed(1),
          onChanged: (v) => setState(() => _attackThreshold = v),
        ),
        const SizedBox(height: 16),
        _buildSliderSetting(
          label: 'Confidence Threshold',
          description: 'Minimum confidence level for alert generation',
          value: _confidenceThreshold,
          min: 0.5,
          max: 1.0,
          divisions: 5,
          displayValue: '${(_confidenceThreshold * 100).toStringAsFixed(0)}%',
          onChanged: (v) => setState(() => _confidenceThreshold = v),
        ),
      ],
    );
  }

  Widget _buildAlertsSection() {
    return _SettingsCard(
      icon: Icons.notifications_active,
      title: 'Alerts',
      description: 'Configure alert and notification behavior',
      children: [
        _buildSliderSetting(
          label: 'Alarm Volume',
          description: 'Volume level for audible alert notifications',
          value: _alarmVolume,
          min: 0.0,
          max: 1.0,
          divisions: 10,
          displayValue: '${(_alarmVolume * 100).toStringAsFixed(0)}%',
          icon: _alarmVolume == 0 ? Icons.volume_off : (_alarmVolume < 0.5 ? Icons.volume_down : Icons.volume_up),
          onChanged: (v) => setState(() => _alarmVolume = v),
        ),
        const SizedBox(height: 16),
        _buildToggleSetting(
          label: 'Notifications',
          description: 'Show desktop notifications when threats are detected',
          value: _notificationsEnabled,
          onChanged: (v) => setState(() => _notificationsEnabled = v),
        ),
      ],
    );
  }

  Widget _buildThemeSection() {
    return _SettingsCard(
      icon: Icons.palette,
      title: 'Theme',
      description: 'Customize the application appearance',
      children: [
        _buildToggleSetting(
          label: 'Dark Mode',
          description: 'Use dark theme (restart recommended for full effect)',
          value: _isDarkMode,
          icon: _isDarkMode ? Icons.dark_mode : Icons.light_mode,
          onChanged: (v) => setState(() => _isDarkMode = v),
        ),
      ],
    );
  }

  Widget _buildDatabaseSection() {
    return _SettingsCard(
      icon: Icons.storage,
      title: 'Database',
      description: 'Manage local data storage',
      children: [
        Row(
          children: [
            const Icon(Icons.storage, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            const Text('Database Size:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(width: 8),
            Text(_getDatabaseSize(), style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _databaseResetting ? null : _resetDatabase,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: _databaseResetting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.danger))
                : const Icon(Icons.delete_forever, size: 18),
            label: Text(_databaseResetting ? 'Resetting...' : 'Reset Database'),
          ),
        ),
      ],
    );
  }

  Widget _buildExportSection() {
    return _SettingsCard(
      icon: Icons.file_download,
      title: 'Export',
      description: 'Configure data export preferences',
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Default Export Path', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    _exportPath.isNotEmpty ? _exportPath : 'Not set (uses Documents folder)',
                    style: TextStyle(
                      color: _exportPath.isNotEmpty ? AppColors.textSecondary : AppColors.textDim,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _pickExportPath,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent),
              ),
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text('Browse', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildToggleSetting(
          label: 'Auto-Save Reports',
          description: 'Automatically save generated reports to export path',
          value: _autoSaveEnabled,
          onChanged: (v) => setState(() => _autoSaveEnabled = v),
        ),
      ],
    );
  }

  Widget _buildGeneralSection() {
    return _SettingsCard(
      icon: Icons.tune,
      title: 'General',
      description: 'General application settings',
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Language', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  SizedBox(height: 4),
                  Text('Application interface language', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            SizedBox(
              width: 160,
              child: DropdownButtonFormField<String>(
                value: _language,
                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: 'English', child: Text('English')),
                  DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
                  DropdownMenuItem(value: 'French', child: Text('French')),
                  DropdownMenuItem(value: 'German', child: Text('German')),
                  DropdownMenuItem(value: 'Japanese', child: Text('Japanese')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _language = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Session Timeout', style: TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  SizedBox(height: 4),
                  Text('Auto-logout after period of inactivity', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            SizedBox(
              width: 160,
              child: DropdownButtonFormField<int>(
                value: _sessionTimeoutMinutes,
                decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 minutes')),
                  DropdownMenuItem(value: 15, child: Text('15 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                  DropdownMenuItem(value: 0, child: Text('Never')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _sessionTimeoutMinutes = v);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSliderSetting({
    required String label,
    required String description,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String displayValue,
    required ValueChanged<double> onChanged,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(displayValue, style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.accent,
            inactiveTrackColor: AppColors.surfaceLight,
            thumbColor: AppColors.accent,
            overlayColor: AppColors.accent.withOpacity(0.15),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildToggleSetting({
    required String label,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
    IconData? icon,
  }) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: value ? AppColors.accent : AppColors.textDim),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
              const SizedBox(height: 2),
              Text(description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: AppColors.accent,
          activeTrackColor: AppColors.accent.withOpacity(0.3),
          inactiveThumbColor: AppColors.textDim,
          inactiveTrackColor: AppColors.surfaceLight,
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final List<Widget> children;

  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: AppColors.accent),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }
}
