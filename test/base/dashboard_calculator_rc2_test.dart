import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_filter.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_calculator.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement m(String id, double amount, MovementType type, String category, DateTime date) =>
  Movement(id:id,title:id,category:category,amount:amount,type:type,date:date);

void main() {
  final data = [
    m('income',100,MovementType.income,'Sueldo',DateTime(2026,11,2)),
    m('food1',20,MovementType.expense,'Comida',DateTime(2026,11,2)),
    m('food2',10,MovementType.expense,'Comida',DateTime(2026,11,3)),
    m('transport',30,MovementType.expense,'Transporte',DateTime(2026,12,1)),
  ];
  test('calcula ingresos, egresos y saldo', () {
    final d=DashboardCalculator.calculate(data);
    expect(d.income,100); expect(d.expenses,60); expect(d.balance,40); expect(d.count,4);
  });
  test('filtra solo ingresos', () {
    expect(DashboardCalculator.calculate(data,filter:const DashboardFilter(type:MovementType.income)).count,1);
  });
  test('filtra rango inclusivo por día', () {
    expect(DashboardCalculator.calculate(data,filter:DashboardFilter(from:DateTime(2026,11,2),to:DateTime(2026,11,3))).count,3);
  });
  test('rango invertido devuelve vacío', () {
    expect(DashboardCalculator.calculate(data,filter:DashboardFilter(from:DateTime(2026,12,2),to:DateTime(2026,11,1))).isEmpty,true);
  });
  test('entrada vacía devuelve DashboardData.empty', () {
    expect(DashboardCalculator.calculate(const <Movement>[]).isEmpty,true);
  });
  test('categorías se ordenan por monto descendente', () {
    expect(DashboardCalculator.calculate(data).expensesByCategory.first.category,'Comida');
  });
  test('categorías empatan alfabéticamente', () {
    final x=[m('a',5,MovementType.expense,'Zeta',DateTime(2026,1,1)),m('b',5,MovementType.expense,'Alfa',DateTime(2026,1,1))];
    expect(DashboardCalculator.calculate(x).expensesByCategory.first.category,'Alfa');
  });
  test('serie mensual ordena cronológicamente y agrupa por mes', () {
    final d=DashboardCalculator.calculate(data);
    expect(d.monthlyBalance.map((e)=>e.month).toList(),[11,12]);
    expect(d.monthlyBalance.first.balance,70);
  });
}
