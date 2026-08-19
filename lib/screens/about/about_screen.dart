import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../core/config/app_config.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('About', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('CyberShield AI Network Intrusion Detection System', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                    ),
                    child: const Icon(Icons.shield, color: AppColors.accent, size: 40),
                  ),
                  const SizedBox(height: 16),
                  Text('CyberShield AI', style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: AppColors.accent)),
                  const SizedBox(height: 4),
                  Text('Network Intrusion Detection System', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 24),
                  _InfoRow(label: 'Version', value: 'v${AppConfig.appVersion}'),
                  _InfoRow(label: 'Build', value: '1.0.0'),
                  _InfoRow(label: 'Platform', value: 'Flutter Windows Desktop'),
                  _InfoRow(label: 'Architecture', value: 'MVVM + Clean Architecture'),
                  _InfoRow(label: 'Detection', value: 'Rule-based + AI (optional)'),
                  _InfoRow(label: 'Database', value: 'SQLite'),
                  _InfoRow(label: 'Release Date', value: 'June 2026'),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _SectionCard(
              title: 'System Overview',
              content: 'CyberShield AI is a professional-grade Network Intrusion Detection System (NIDS) Simulator '
                  'designed for Security Operations Centers (SOC). It simulates realistic network traffic, '
                  'generates thousands of packets per second, detects cyber threats in real-time using '
                  'rule-based and AI-powered analysis, and provides comprehensive analytics and reporting.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Features',
              content: '• Real-time packet generation and analysis\n'
                  '• 16+ supported network protocols\n'
                  '• 30+ simulated attack types\n'
                  '• Rule-based detection engine with 12 detection rules\n'
                  '• Optional AI integration via TensorFlow Lite\n'
                  '• Live analytics with 10+ chart types\n'
                  '• Professional report generation (PDF/CSV)\n'
                  '• Windows desktop notifications and alarm sounds\n'
                  '• SQLite persistent storage\n'
                  '• 100,000+ simulated packet support',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Technology Stack',
              content: '• Flutter (Windows Desktop)\n'
                  '• Dart programming language\n'
                  '• Provider for state management\n'
                  '• SQLite (sqflite_common_ffi) for data persistence\n'
                  '• fl_chart for real-time data visualization\n'
                  '• pdf/printing for report generation\n'
                  '• local_notifier for desktop notifications\n'
                  '• audioplayers for alarm sounds',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Disclaimer',
              content: 'CyberShield AI is a simulation tool designed for educational and training purposes. '
                  'It does not capture real network packets. All traffic is synthetically generated '
                  'to simulate realistic network scenarios. This tool should not be used as a '
                  'replacement for production-grade NIDS solutions.',
            ),
            const SizedBox(height: 32),
            Center(
              child: Text(
                '© ${DateTime.now().year} CyberShield AI. All rights reserved.',
                style: const TextStyle(color: AppColors.textDim, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          ),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String content;

  const _SectionCard({required this.title, required this.content});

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
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.accent)),
          const SizedBox(height: 8),
          Text(content, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5)),
        ],
      ),
    );
  }
}
