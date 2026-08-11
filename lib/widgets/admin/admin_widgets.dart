import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/message_model.dart';

/// Tarjeta KPI del dashboard.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: c),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Gráfico de estados de propiedades.
class PropertyStatusChart extends StatelessWidget {
  const PropertyStatusChart({super.key, required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final sections = <PieChartSectionData>[
      _section(stats.available, 'Disponibles', const Color(0xFF2E7D4F)),
      _section(stats.sold, 'Vendidas', const Color(0xFFB91C1C)),
      _section(stats.rented, 'Alquiladas', const Color(0xFF1D4ED8)),
      _section(stats.reserved, 'Reservadas', const Color(0xFFD97706)),
      _section(stats.pending, 'Pendientes', const Color(0xFF6B7280)),
    ].where((e) => e.value > 0).toList();

    if (sections.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Sin datos aún')),
      );
    }

    return SizedBox(
      height: 220,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 42,
          sections: sections,
        ),
      ),
    );
  }

  PieChartSectionData _section(int value, String title, Color color) {
    return PieChartSectionData(
      value: value.toDouble(),
      title: '$value',
      color: color,
      radius: 48,
      titleStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }
}
