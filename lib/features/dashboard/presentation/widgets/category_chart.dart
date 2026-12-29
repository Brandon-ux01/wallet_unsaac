
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

class CategoryChart extends StatelessWidget {
  const CategoryChart({
    super.key,
    required this.data,
  });

  final List<CategoryTotal> data;

  static const List<Color> _colors = [
    Colors.indigo,
    Colors.teal,
    Colors.orange,
    Colors.pink,
    Colors.blue,
    Colors.green,
    Colors.purple,
  ];

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Text(
        'Sin gastos para el filtro seleccionado.',
      );
    }

    final total = data.fold<double>(
      0,
      (sum, item) => sum + item.amount.toDouble(),
    );

    if (total <= 0) {
      return const Text(
        'Sin gastos para el filtro seleccionado.',
      );
    }

    final sections = data.asMap().entries.map((entry) {
      final item = entry.value;
      final amount = item.amount.toDouble();
      final percentage = (amount / total) * 100;

      return PieChartSectionData(
        value: amount,
        color: _colors[entry.key % _colors.length],
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 75,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      );
    }).toList();

    return Column(
      key: const Key('category-chart'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 220,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 25,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: data.asMap().entries.map((entry) {
            final item = entry.value;
            final color = _colors[entry.key % _colors.length];

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.category}: S/ ${item.amount.toStringAsFixed(2)}',
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
