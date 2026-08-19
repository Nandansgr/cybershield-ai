import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Help & Documentation', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Learn how to use CyberShield AI NIDS Simulator', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                _HelpCard(
                  icon: Icons.play_circle,
                  title: 'Getting Started',
                  content: 'Start by logging into the system. Once authenticated, you will see the main dashboard. '
                      'Use the sidebar to navigate between different modules.\n\n'
                      'To begin monitoring network traffic:\n'
                      '1. Navigate to "Traffic Monitor"\n'
                      '2. Click "Start Simulation"\n'
                      '3. Select a traffic pattern from the dropdown\n'
                      '4. Adjust packet rate as needed',
                ),
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.security,
                  title: 'Simulating Attacks',
                  content: 'The Attack Simulator allows you to simulate various cyberattacks:\n\n'
                      '1. Go to "Attack Simulator"\n'
                      '2. Select an attack type from the dropdown (e.g., Port Scanning, DDoS, Brute Force)\n'
                      '3. Set intensity (1-100) - higher values generate more aggressive traffic\n'
                      '4. Choose duration or set to continuous\n'
                      '5. Configure target and source IP ranges\n'
                      '6. Click "Start Attack" to begin simulation\n\n'
                      'The Detection Engine will automatically analyze all generated traffic.',
                ),
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.radar,
                  title: 'Detection Engine',
                  content: 'The Detection Engine uses rule-based analysis to identify threats in real-time:\n\n'
                      'Detection Rules include:\n'
                      '- Port scanning detection\n'
                      '- Brute force attack detection\n'
                      '- DDoS and flood detection\n'
                      '- Malware C2 communication detection\n'
                      '- Data exfiltration detection\n'
                      '- DNS abuse detection\n'
                      '- Beaconing detection\n'
                      '- Lateral movement detection\n\n'
                      'AI Integration: If a TensorFlow Lite model is provided, the engine can use '
                      'AI-based detection alongside rule-based detection for improved accuracy.',
                ),
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.analytics,
                  title: 'Analytics & Reports',
                  content: 'The Analytics module provides real-time visualizations:\n\n'
                      '- Traffic Timeline: View packet volume over time\n'
                      '- Threat Distribution: See severity breakdown\n'
                      '- Protocol Distribution: Analyze protocol usage\n'
                      '- Top Threats: Identify most common attacks\n\n'
                      'Reports can be exported in PDF or CSV format from the Reports section.',
                ),
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.settings,
                  title: 'Configuration',
                  content: 'Key settings you can configure:\n\n'
                      '- Simulation Speed: Controls how fast traffic is generated\n'
                      '- Packets Per Second: Adjust traffic volume\n'
                      '- Alarm Volume: Control alert sound volume\n'
                      '- Notifications: Enable/disable desktop notifications\n'
                      '- Attack Thresholds: Set sensitivity for detection\n'
                      '- Export Path: Choose where reports are saved',
                ),
                const SizedBox(height: 12),
                _HelpCard(
                  icon: Icons.tips_and_updates,
                  title: 'Tips & Best Practices',
                  content: '• Start with "Normal Traffic" to establish baseline behavior\n'
                      '• Gradually introduce attacks to test detection capabilities\n'
                      '• Monitor the dashboard for real-time threat updates\n'
                      '• Use filters in Traffic Monitor to focus on specific protocols\n'
                      '• Export regular reports for compliance documentation\n'
                      '• Acknowledge alerts to track incident response progress\n'
                      '• Review Threat Logs for post-incident analysis\n'
                      '• Adjust detection thresholds based on your environment needs',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;

  const _HelpCard({required this.icon, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, color: AppColors.accent, size: 22),
              const SizedBox(width: 10),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 12),
          Text(content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
        ],
      ),
    );
  }
}
