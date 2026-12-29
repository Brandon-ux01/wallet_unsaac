import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.data});
  final List<MonthlyBalance> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('Sin movimientos para el periodo seleccionado.');
    return SizedBox(key:const Key('monthly-chart'),height:240,child:BarChart(BarChartData(
      minY:data.map((e)=>e.balance).reduce((a,b)=>a<b?a:b)<0?data.map((e)=>e.balance).reduce((a,b)=>a<b?a:b)*1.2:0,
      maxY:data.map((e)=>e.balance).reduce((a,b)=>a>b?a:b)>0?data.map((e)=>e.balance).reduce((a,b)=>a>b?a:b)*1.2:0,
      titlesData:FlTitlesData(bottomTitles:AxisTitles(sideTitles:SideTitles(showTitles:true,getTitlesWidget:(v,m){final i=v.toInt();return i>=0&&i<data.length?Padding(padding:const EdgeInsets.only(top:5),child:Text(data[i].label,style:const TextStyle(fontSize:10))):const SizedBox();}))),
      barGroups:data.asMap().entries.map((e)=>BarChartGroupData(x:e.key,barRods:[BarChartRodData(toY:e.value.balance,color:e.value.balance>=0?Colors.teal:Colors.red,width:14)] )).toList(),
    )));
  }
}
