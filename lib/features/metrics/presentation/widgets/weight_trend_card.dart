import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/metrics/domain/weight_trend.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';

String _kg(double v, {bool signed = false}) {
  final s = v.abs().toStringAsFixed(1).replaceAll('.', ',');
  if (!signed) return s;
  if (v.abs() < 0.05) return '0,0';
  return '${v < 0 ? '−' : '+'}$s';
}

/// Tendencia real del peso: media de 7 días, ritmo semanal y fecha estimada.
class WeightTrendCard extends StatelessWidget {
  const WeightTrendCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FitnessController>();
    return Obx(() {
      final trend = c.trend;
      if (trend == null) return const SizedBox.shrink();
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(trend: trend),
            const SizedBox(height: 16),
            _Insight(trend: trend),
            if (trend.points.length >= 2) ...[
              const SizedBox(height: 20),
              SizedBox(height: 180, child: _TrendChart(trend: trend)),
              const SizedBox(height: 8),
              const _Legend(),
            ],
          ],
        ),
      );
    });
  }
}

class _Header extends StatelessWidget {
  final WeightTrend trend;
  const _Header({required this.trend});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final rate = trend.weeklyRate;
    final rateColor = switch (trend.direction) {
      TrendDirection.towardGoal => AppColors.brandText(context),
      TrendDirection.awayFromGoal => AppColors.warning,
      _ => muted,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tendencia', style: theme.textTheme.titleSmall?.copyWith(color: muted)),
              const SizedBox(height: 2),
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: _kg(trend.current),
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, height: 1.1)),
                TextSpan(text: ' kg', style: TextStyle(fontSize: 16, color: muted)),
              ])),
              Text('Media de 7 días', style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ],
          ),
        ),
        if (rate != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${_kg(rate, signed: true)} kg',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: rateColor)),
              Text('por semana', style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ],
          ),
      ],
    );
  }
}

class _Insight extends StatelessWidget {
  final WeightTrend trend;
  const _Insight({required this.trend});

  (IconData, Color, String) _message(BuildContext context) {
    final brand = AppColors.brandText(context);
    final rate = trend.weeklyRate;
    final goal = trend.goal;
    if (rate == null) {
      return (
        Icons.info_outline_rounded,
        AppColors.secondary,
        'Pésate 3 o más veces durante una semana para calcular tu ritmo.',
      );
    }
    if (goal == null || goal <= 0) {
      return (
        Icons.flag_outlined,
        AppColors.secondary,
        'Define tu peso objetivo en Perfil para ver cuándo llegarías.',
      );
    }
    if (trend.reachedGoal) {
      return (Icons.emoji_events_outlined, brand,
          '¡Estás en tu peso objetivo! Mantén tus hábitos.');
    }
    final pct = trend.weeklyPercent!.abs();
    final losing = goal < trend.current;
    switch (trend.direction) {
      case TrendDirection.towardGoal:
        final eta = trend.eta;
        final when = eta == null ? 'en más de 2 años' : 'hacia ${DateFormat("d 'de' MMMM", 'es_ES').format(eta)}';
        if (losing && pct > 1) {
          return (Icons.warning_amber_rounded, AppColors.warning,
              'Bajas muy rápido (${pct.toStringAsFixed(1).replaceAll('.', ',')}\u00A0% por semana). Más de 1\u00A0% puede costarte músculo: sube un poco las calorías.');
        }
        if (!losing && pct > 0.5) {
          return (Icons.warning_amber_rounded, AppColors.warning,
              'Subes rápido: más de 0,5\u00A0% por semana suele ser grasa. Baja un poco las calorías.');
        }
        return (Icons.check_circle_outline_rounded, brand,
            'Buen ritmo. Llegarías a ${_kg(goal).replaceAll(',0', '')} kg $when.');
      case TrendDirection.awayFromGoal:
        return (
          Icons.trending_flat_rounded,
          AppColors.warning,
          losing
              ? 'Tu peso sube y tu meta es bajar. Revisa tus porciones en Nutrición.'
              : 'Tu peso baja y tu meta es subir. Suma una comida o una colación.',
        );
      case TrendDirection.stable:
      case TrendDirection.noGoal:
        return (
          Icons.trending_flat_rounded,
          AppColors.secondary,
          losing
              ? 'Tu peso está estable. Para bajar, reduce unas 200 kcal al día.'
              : 'Tu peso está estable. Para subir, suma unas 200 kcal al día.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, text) = _message(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35))),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  final WeightTrend trend;
  const _TrendChart({required this.trend});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final first = trend.points.first.day;
    double x(DateTime d) => d.difference(first).inDays.toDouble();
    final values = [
      for (final p in trend.points) ...[p.weight, p.average],
      if (trend.goal != null && trend.goal! > 0) trend.goal!,
    ];
    final minY = (values.reduce((a, b) => a < b ? a : b) - 1).floorToDouble();
    final maxY = (values.reduce((a, b) => a > b ? a : b) + 1).ceilToDouble();
    final maxX = x(trend.points.last.day);
    final muted = scheme.onSurface.withValues(alpha: 0.5);

    return LineChart(LineChartData(
      minY: minY,
      maxY: maxY,
      minX: 0,
      maxX: maxX == 0 ? 1 : maxX,
      gridData: FlGridData(
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: scheme.onSurface.withValues(alpha: 0.06), strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                ? const SizedBox.shrink()
                : Text(v.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: muted)),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            interval: maxX <= 0 ? 1 : (maxX / 3).ceilToDouble().clamp(1, 9999),
            getTitlesWidget: (v, meta) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                DateFormat('d MMM', 'es_ES').format(first.add(Duration(days: v.round()))),
                style: TextStyle(fontSize: 10, color: muted),
              ),
            ),
          ),
        ),
      ),
      extraLinesData: ExtraLinesData(horizontalLines: [
        if (trend.goal != null && trend.goal! > 0 && trend.goal! >= minY && trend.goal! <= maxY)
          HorizontalLine(
            y: trend.goal!,
            color: AppColors.brandText(context).withValues(alpha: 0.5),
            strokeWidth: 1.5,
            dashArray: [6, 4],
          ),
      ]),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (spots) => spots
              .map((s) => LineTooltipItem(
                    '${s.barIndex == 0 ? 'Registro' : 'Media'}: ${_kg(s.y)} kg',
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                  ))
              .toList(),
        ),
      ),
      lineBarsData: [
        // Registros diarios: solo puntos.
        LineChartBarData(
          spots: [for (final p in trend.points) FlSpot(x(p.day), p.weight)],
          barWidth: 0,
          color: Colors.transparent,
          dotData: FlDotData(
            getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
              radius: 3,
              color: scheme.onSurface.withValues(alpha: 0.25),
              strokeWidth: 0,
            ),
          ),
        ),
        // Media de 7 días: la línea que importa.
        LineChartBarData(
          spots: [for (final p in trend.points) FlSpot(x(p.day), p.average)],
          isCurved: true,
          preventCurveOverShooting: true,
          color: AppColors.primary,
          barWidth: 3.5,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.primary.withValues(alpha: 0.12),
          ),
        ),
      ],
    ));
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface;
    Widget item(Widget mark, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
          mark,
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, color: muted.withValues(alpha: 0.6))),
        ]);
    return Wrap(spacing: 16, runSpacing: 4, children: [
      item(Container(width: 14, height: 3, color: AppColors.primary), 'Media 7 días'),
      item(
          Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: muted.withValues(alpha: 0.25), shape: BoxShape.circle)),
          'Registro diario'),
      item(Container(width: 14, height: 1.5, color: AppColors.brandText(context).withValues(alpha: 0.5)), 'Meta'),
    ]);
  }
}
