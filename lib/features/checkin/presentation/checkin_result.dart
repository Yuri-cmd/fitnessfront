import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';

String checkinDate(DateTime d) => DateFormat("d 'de' MMMM", 'es_ES').format(d);
String checkinWeekday(DateTime d) => DateFormat("EEEE d 'de' MMMM", 'es_ES').format(d);
String checkinKg(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} kg';

/// Al guardar un control: su resultado y cuándo toca el siguiente.
Future<void> showCheckinResult(BuildContext context, Checkin checkin, CheckinStatus? status) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => _ResultSheet(checkin: checkin, status: status),
    );

class _ResultSheet extends StatelessWidget {
  final Checkin checkin;
  final CheckinStatus? status;
  const _ResultSheet({required this.checkin, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = checkin.analysis;
    final due = status?.nextDueAt;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (a != null && a.score != null)
            CheckinAnalysisView(checkin: checkin, analysis: a)
          else ...[
            Icon(a == null ? Icons.cloud_done_outlined : Icons.flag_rounded,
                size: 48, color: AppColors.brandText(context)),
            const SizedBox(height: 12),
            Text(
              a == null ? 'Tu control quedó guardado' : 'Tu punto de partida está listo',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              a == null
                  ? 'La IA no estaba disponible para calificarlo. Vuelve a intentarlo en Progreso → Fotos.'
                  : 'Guardamos tu peso (${checkinKg(checkin.weight)}) y tus 3 fotos. La próxima vez '
                      'repítelas en el mismo lugar, con la misma luz y a la misma distancia.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
          ],
          if (due != null) ...[
            const SizedBox(height: 20),
            AppCard(
              color: AppColors.primary.withValues(alpha: 0.16),
              child: Row(
                children: [
                  const Icon(Icons.event_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Vuelve el ${checkinWeekday(due)}', style: theme.textTheme.titleSmall),
                        Text(
                          a != null && a.score == null
                              ? 'En ${status!.daysLeft} días recibirás tu primera calificación.'
                              : 'En ${status!.daysLeft} días recibirás tu siguiente calificación.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton(
              onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ],
      ),
    );
  }
}

/// Nota, resumen y comentarios de un control.
class CheckinAnalysisView extends StatelessWidget {
  final Checkin checkin;
  final CheckinAnalysis analysis;
  const CheckinAnalysisView({super.key, required this.checkin, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = analysis;
    final change = a.weightChange;
    final days = a.daysSincePrevious;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (a.score != null) ...[
              _Score(score: a.score!),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.score == null ? 'Tu punto de partida' : 'Tu avance',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    change == null
                        ? '${checkinDate(checkin.createdAt)} · ${checkinKg(checkin.weight)}'
                        : '${checkinKg(checkin.weight)} (${change > 0 ? '+' : change < 0 ? '−' : ''}${checkinKg(change.abs())} en $days ${days == 1 ? 'día' : 'días'})',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(a.summary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        for (final o in a.observations)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  switch (o.trend) {
                    'better' => Icons.trending_up_rounded,
                    'focus' => Icons.adjust_rounded,
                    _ => Icons.trending_flat_rounded,
                  },
                  size: 20,
                  color: switch (o.trend) {
                    'better' => AppColors.brandText(context),
                    'focus' => AppColors.warning,
                    _ => theme.colorScheme.onSurfaceVariant,
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.area, style: theme.textTheme.titleSmall),
                      Text(o.detail, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (a.nextSteps.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Para esta semana', style: theme.textTheme.titleSmall),
          for (final step in a.nextSteps)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('• $step', style: theme.textTheme.bodyMedium),
            ),
        ],
      ],
    );
  }
}

class _Score extends StatelessWidget {
  final int score;
  const _Score({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 6 ? AppColors.primary : AppColors.warning;
    return Semantics(
      label: 'Nota de avance: $score de 10',
      excludeSemantics: true,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: score / 10,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: color.withValues(alpha: 0.18),
            ),
            Center(
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$score',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                const TextSpan(text: '/10', style: TextStyle(fontSize: 11)),
              ])),
            ),
          ],
        ),
      ),
    );
  }
}
