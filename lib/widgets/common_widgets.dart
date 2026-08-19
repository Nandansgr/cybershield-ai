import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? color;
  final String? subtitle;
  final Widget? trailing;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.color,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
              color: (color ?? AppColors.accent).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color ?? AppColors.accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: color ?? AppColors.accent)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Theme.of(context).textTheme.labelSmall),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatusIndicator extends StatelessWidget {
  final bool active;
  final String label;
  final Color? activeColor;

  const StatusIndicator({
    super.key,
    required this.active,
    required this.label,
    this.activeColor,
  });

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
            color: active ? (activeColor ?? AppColors.safe) : AppColors.textDim,
            boxShadow: active ? [
              BoxShadow(
                color: (activeColor ?? AppColors.safe).withOpacity(0.5),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ] : [],
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelLarge),
      ],
    );
  }
}

class SeverityBadge extends StatelessWidget {
  final String severity;
  final double? fontSize;

  const SeverityBadge({super.key, required this.severity, this.fontSize});

  Color getSeverityColor() {
    switch (severity.toLowerCase()) {
      case 'critical':
        return AppColors.critical;
      case 'high':
        return AppColors.danger;
      case 'medium':
        return AppColors.warning;
      case 'low':
        return AppColors.warning;
      default:
        return AppColors.safe;
    }
  }

  IconData getSeverityIcon() {
    switch (severity.toLowerCase()) {
      case 'critical':
        return Icons.warning;
      case 'high':
        return Icons.arrow_upward;
      case 'medium':
        return Icons.remove_red_eye;
      case 'low':
        return Icons.info_outline;
      default:
        return Icons.check_circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: getSeverityColor().withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: getSeverityColor().withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(getSeverityIcon(), size: (fontSize ?? 12) - 2, color: getSeverityColor()),
          const SizedBox(width: 4),
          Text(
            severity.toUpperCase(),
            style: TextStyle(
              color: getSeverityColor(),
              fontSize: fontSize ?? 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: AppColors.textDim),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.textDim)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}

class ThreatPieChart extends StatelessWidget {
  final Map<String, int> data;

  const ThreatPieChart({super.key, required this.data});

  Color _getColor(String key) {
    switch (key.toLowerCase()) {
      case 'critical':
        return AppColors.critical;
      case 'high':
        return AppColors.danger;
      case 'medium':
        return AppColors.warning;
      case 'low':
        return AppColors.warning;
      case 'normal':
        return AppColors.safe;
      default:
        return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) {
      return const Center(child: Text('No data', style: TextStyle(color: AppColors.textDim)));
    }
    return Column(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sections: data.entries.map((e) {
                final percentage = e.value / total;
                return PieChartSectionData(
                  value: percentage * 100,
                  title: '${(percentage * 100).toStringAsFixed(0)}%',
                  color: _getColor(e.key),
                  radius: 50,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                );
              }).toList(),
              centerSpaceRadius: 20,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: data.entries.map((e) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: _getColor(e.key), shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text('${e.key}: ${Formatters.formatNumber(e.value)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

class LineChartWidget extends StatelessWidget {
  final List<FlSpot> spots;
  final Color lineColor;
  final String? label;
  final bool showDots;

  const LineChartWidget({
    super.key,
    required this.spots,
    this.lineColor = AppColors.accent,
    this.label,
    this.showDots = false,
  });

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) {
      return const Center(child: Text('No data', style: TextStyle(color: AppColors.textDim)));
    }
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: AppColors.cardBorder, strokeWidth: 0.5);
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: lineColor,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(show: showDots),
            belowBarData: BarAreaData(show: true, color: lineColor.withOpacity(0.1)),
          ),
        ],
        minX: spots.first.x,
        maxX: spots.last.x,
        minY: 0,
      ),
    );
  }
}

class AlertBanner extends StatelessWidget {
  final String title;
  final String message;
  final String severity;
  final VoidCallback onDismiss;

  const AlertBanner({
    super.key,
    required this.title,
    required this.message,
    required this.severity,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    switch (severity.toLowerCase()) {
      case 'critical':
        bgColor = AppColors.critical;
        break;
      case 'high':
        bgColor = AppColors.danger;
        break;
      case 'medium':
        bgColor = AppColors.warning;
        break;
      default:
        bgColor = AppColors.info;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(message, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 18),
            onPressed: onDismiss,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  final String hintText;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  const SearchField({
    super.key,
    this.hintText = 'Search...',
    required this.onChanged,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textDim),
          filled: true,
          fillColor: AppColors.surfaceLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          isDense: true,
        ),
      ),
    );
  }
}

class FilterChips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;

  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final isSelected = option == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(option, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.accent : AppColors.textSecondary)),
              selected: isSelected,
              onSelected: (_) => onChanged(option),
              selectedColor: AppColors.accent.withOpacity(0.15),
              checkmarkColor: AppColors.accent,
              side: BorderSide(color: isSelected ? AppColors.accent : AppColors.cardBorder),
            ),
          );
        }).toList(),
      ),
    );
  }
}
