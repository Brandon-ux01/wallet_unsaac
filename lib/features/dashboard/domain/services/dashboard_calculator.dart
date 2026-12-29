import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

abstract final class DashboardCalculator {
  static DashboardData calculate(List<Movement> movements, {DashboardFilter filter = const DashboardFilter()}) {
    if (filter.from != null && filter.to != null && filter.from!.isAfter(filter.to!)) return const DashboardData.empty();
    bool inRange(Movement m) {
      final day = DateTime(m.date.year, m.date.month, m.date.day);
      if (filter.from != null && day.isBefore(DateTime(filter.from!.year, filter.from!.month, filter.from!.day))) return false;
      if (filter.to != null && day.isAfter(DateTime(filter.to!.year, filter.to!.month, filter.to!.day))) return false;
      if (filter.type != null && m.type != filter.type) return false;
      return true;
    }
    final selected = movements.where(inRange).toList();
    if (selected.isEmpty) return const DashboardData.empty();
    final income = selected.where((m) => m.isIncome).fold<double>(0, (s,m)=>s+m.amount);
    final expenses = selected.where((m) => !m.isIncome).fold<double>(0, (s,m)=>s+m.amount);
    final categories = <String,double>{};
    for (final m in selected.where((m)=>!m.isIncome)) { categories[m.category] = (categories[m.category] ?? 0)+m.amount; }
    final categoryTotals = categories.entries.map((e)=>CategoryTotal(category:e.key,amount:e.value)).toList()
      ..sort((a,b) { final c=b.amount.compareTo(a.amount); return c != 0 ? c : a.category.compareTo(b.category); });
    final months = <String,double>{};
    final monthDates = <String,DateTime>{};
    for (final m in selected) {
      final key = '${m.date.year}-${m.date.month.toString().padLeft(2,'0')}';
      months[key] = (months[key] ?? 0)+m.signedAmount;
      monthDates[key] = DateTime(m.date.year,m.date.month);
    }
    final monthly = months.entries.toList()..sort((a,b)=>a.key.compareTo(b.key));
    return DashboardData(income:income,expenses:expenses,balance:income-expenses,count:selected.length,
      expensesByCategory:categoryTotals,monthlyBalance:monthly.map((e)=>MonthlyBalance(year:monthDates[e.key]!.year,month:monthDates[e.key]!.month,balance:e.value)).toList());
  }
}
