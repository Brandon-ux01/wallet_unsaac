import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Calcula los indicadores del panel a partir de los movimientos reales.
///
/// Es una función pura: no conoce Firestore, `BuildContext` ni el estado de la
/// pantalla. La página le pasa los movimientos del `MovementsBloc` (que vienen
/// de `users/{uid}/transactions`) y los filtros elegidos, y recibe un
/// [DashboardData] listo para pintarse. Al ser pura se puede probar con datos
/// fijos, sin red ni emuladores.
abstract final class DashboardCalculator {
  /// Totales, gastos por categoría y saldo por mes del conjunto filtrado.
  ///
  /// Reglas:
  /// - el rango de fechas es inclusivo por día; si `from` es posterior a `to`,
  ///   el resultado queda vacío;
  /// - si se indica [DashboardFilter.type], solo se consideran movimientos de
  ///   ese tipo (afecta también a las categorías y a la serie mensual);
  /// - las categorías se ordenan por monto descendente y, en empate, por
  ///   nombre ascendente;
  /// - la serie mensual se ordena cronológicamente y agrupa por año y mes.
  static DashboardData calculate(
    List<Movement> movements, {
    DashboardFilter filter = const DashboardFilter(),
  }) {
    if (_isInvertedRange(filter)) return const DashboardData.empty();

    final selected = movements
        .where((movement) => _matchesFilter(movement, filter))
        .toList(growable: false);
    if (selected.isEmpty) return const DashboardData.empty();

    final income = _sum(selected.where((movement) => movement.isIncome));
    final expenses = _sum(selected.where((movement) => !movement.isIncome));

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      count: selected.length,
      expensesByCategory: _expensesByCategory(selected),
      monthlyBalance: _monthlyBalance(selected),
    );
  }

  /// Un rango con `from` posterior a `to` no puede contener movimientos.
  static bool _isInvertedRange(DashboardFilter filter) {
    final from = filter.from;
    final to = filter.to;
    return from != null && to != null && from.isAfter(to);
  }

  static bool _matchesFilter(Movement movement, DashboardFilter filter) {
    final from = filter.from;
    if (from != null && _dayOf(movement.date).isBefore(_dayOf(from))) {
      return false;
    }
    final to = filter.to;
    if (to != null && _dayOf(movement.date).isAfter(_dayOf(to))) {
      return false;
    }
    final type = filter.type;
    if (type != null && movement.type != type) return false;
    return true;
  }

  /// Descarta la hora: el filtro compara días completos, no instantes.
  static DateTime _dayOf(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static double _sum(Iterable<Movement> movements) =>
      movements.fold<double>(0, (total, movement) => total + movement.amount);

  /// Gastos agrupados por categoría, de mayor a menor monto.
  static List<CategoryTotal> _expensesByCategory(List<Movement> movements) {
    final totals = <String, double>{};
    for (final movement in movements) {
      if (movement.isIncome) continue;
      totals[movement.category] =
          (totals[movement.category] ?? 0) + movement.amount;
    }

    final categories = totals.entries
        .map((entry) => CategoryTotal(category: entry.key, amount: entry.value))
        .toList();
    categories.sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0 ? byAmount : a.category.compareTo(b.category);
    });
    return categories;
  }

  /// Saldo neto por mes (ingresos menos egresos), en orden cronológico.
  static List<MonthlyBalance> _monthlyBalance(List<Movement> movements) {
    final totals = <DateTime, double>{};
    for (final movement in movements) {
      final month = DateTime(movement.date.year, movement.date.month);
      totals[month] = (totals[month] ?? 0) + movement.signedAmount;
    }

    final months = totals.keys.toList()..sort();
    return months
        .map(
          (month) => MonthlyBalance(
            year: month.year,
            month: month.month,
            balance: totals[month] ?? 0,
          ),
        )
        .toList(growable: false);
  }
}
