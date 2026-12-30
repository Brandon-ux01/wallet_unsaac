import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Gráfica de barras con el saldo neto de cada mes.
///
/// Las barras positivas (teal) son meses con superávit y las negativas (rojo)
/// meses con déficit. Los datos ya vienen ordenados y filtrados por
/// `DashboardCalculator`; este widget solo los dibuja.
class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.data});

  final List<MonthlyBalance> data;

  /// Altura fija del área de dibujo, en píxeles lógicos.
  static const double _chartHeight = 240;

  /// Margen sobre el valor máximo/mínimo para que las barras no toquen el borde.
  static const double _rangePadding = 1.2;

  static const Color _positiveColor = Colors.teal;
  static const Color _negativeColor = Colors.red;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Text('Sin movimientos para el periodo seleccionado.');
    }

    final balances = data.map((item) => item.balance);
    final lowest = balances.reduce((a, b) => a < b ? a : b);
    final highest = balances.reduce((a, b) => a > b ? a : b);

    return SizedBox(
      key: const Key('monthly-chart'),
      height: _chartHeight,
      child: BarChart(
        BarChartData(
          // Si todos los saldos son positivos la base es 0; si hay negativos,
          // se deja aire por debajo para que la barra se vea completa.
          minY: lowest < 0 ? lowest * _rangePadding : 0,
          maxY: highest > 0 ? highest * _rangePadding : 0,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final item = data[group.x];
                return BarTooltipItem(
                  '${item.label}\n${rod.toY.toStringAsFixed(2)}',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 46,
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= data.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      data[index].label,
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var index = 0; index < data.length; index++)
              BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: data[index].balance,
                    color: data[index].balance >= 0
                        ? _positiveColor
                        : _negativeColor,
                    width: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
