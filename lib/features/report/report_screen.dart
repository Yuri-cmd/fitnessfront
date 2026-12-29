import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:fit_tracker_app/features/report/report_controller.dart';
import 'package:fit_tracker_app/features/report/report_models.dart';

String _week(DateTime start) {
  final end = start.add(const Duration(days: 6));
  final month = DateFormat('MMM', 'es_ES');
  return start.month == end.month
      ? '${start.day} – ${end.day} ${month.format(end)}'
      : '${start.day} ${month.format(start)} – ${end.day} ${month.format(end)}';
}

String _number(num value) => NumberFormat.decimalPattern('es_ES').format(value);

class ReportScreen extends StatefulWidget {
  /// Informe del historial; sin él se muestra el de la última semana.
  final WeeklyReport? past;
  const ReportScreen({super.key, this.past});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final c = Get.find<ReportController>();
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.past == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
    }
  }

  Future<void> _prepare() async {
    if (c.status.value == null) await c.load();
    if (!mounted) return;
    final s = c.status.value;
    if (s == null) {
      setState(() => _error = 'No se pudo cargar tu resumen. Revisa tu internet.');
      return;
    }
    if (s.report == null && s.available) {
      final accepted = await ensureAiConsent(
        context,
        key: 'ai_report_consent',
        message: 'Para escribir tu resumen enviamos a Google Gemini los datos de tu semana: '
            'entrenamientos, series por músculo, peso, calorías, proteína y tu objetivo. '
            'No enviamos tu nombre, tu correo ni tus fotos. Es orientativo y no reemplaza a un profesional.',
      );
      if (!mounted) return;
      if (!accepted) {
        Navigator.of(context).pop();
        return;
      }
      setState(() => _error = null);
      final error = await c.generate();
      if (!mounted) return;
      if (error != null) {
        setState(() => _error = error);
        return;
      }
    }
    if (c.status.value?.report != null) await c.markSeen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resumen semanal')),
      body: widget.past != null
          ? _ReportView(report: widget.past!)
          : Obx(() {
              final s = c.status.value;
              final generating = c.isGenerating.value;
              if (_error != null && !generating) {
                return EmptyStateView(
                  icon: Icons.cloud_off_rounded,
                  title: 'No pudimos crear tu resumen',
                  subtitle: _error!,
                  action: TextButton(
                    onPressed: () {
                      setState(() => _error = null);
                      _prepare();
                    },
                    child: const Text('Reintentar'),
                  ),
                );
              }
              if (s != null && s.report != null) {
                return _ReportView(report: s.report!, history: s.history);
              }
              if (s != null && !s.available) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
                  children: [
                    const EmptyStateView(
                      icon: Icons.insights_rounded,
                      title: 'Tu primer resumen llega el lunes',
                      subtitle: 'Registra entrenamientos, comidas o tu peso durante la semana.',
                    ),
                    _History(history: s.history),
                  ],
                );
              }
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    if (generating) ...[
                      const SizedBox(height: 16),
                      const Text('Analizando tu semana…'),
                    ],
                  ],
                ),
              );
            }),
    );
  }
}

class _ReportView extends StatelessWidget {
  final WeeklyReport report;
  final List<WeeklyReport> history;
  const _ReportView({required this.report, this.history = const []});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = report;
    final change = r.weightChange;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(_week(r.weekStart), style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(r.headline, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 10),
        Text(r.summary, style: theme.textTheme.bodyLarge?.copyWith(height: 1.45)),
        const SizedBox(height: 18),
        _StatRow(
          left: _Stat(
            label: 'Entrenamientos',
            value: r.plannedDays == null ? '${r.workouts}' : '${r.workouts} de ${r.plannedDays}',
            detail: 'Semana anterior: ${r.previousWorkouts}',
          ),
          right: _Stat(
            label: 'Volumen',
            value: '${_number(r.volume.round())} kg',
            detail: 'Semana anterior: ${_number(r.previousVolume.round())}',
          ),
        ),
        const SizedBox(height: 10),
        _StatRow(
          left: _Stat(
            label: 'Peso promedio',
            value: r.weight == null ? '—' : '${_number(r.weight!)} kg',
            detail: r.weight == null
                ? 'Sin registros'
                : change == null
                    ? 'Primera semana con datos'
                    : change == 0
                        ? 'Igual que la anterior'
                        : '${change > 0 ? '+' : '−'}${_number(change.abs())} kg',
          ),
          right: _Stat(
            label: 'Calorías al día',
            value: r.avgCalories == null ? '—' : _number(r.avgCalories!),
            detail: r.avgCalories == null
                ? 'Sin comidas registradas'
                : '${r.targetCalories == null ? '' : 'Meta ${_number(r.targetCalories!)} · '}${r.mealDays} ${r.mealDays == 1 ? 'día' : 'días'}',
          ),
        ),
        if (r.adjustments.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Ajustes para esta semana', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          for (final a in r.adjustments) ...[
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (a.area) {
                      'nutrition' => Icons.restaurant_rounded,
                      'weight' => Icons.monitor_weight_outlined,
                      'recovery' => Icons.bedtime_outlined,
                      _ => Icons.fitness_center_rounded,
                    },
                    color: AppColors.brandText(context),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.title, style: theme.textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(a.detail,
                            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (r.wins.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Lo que salió bien', style: theme.textTheme.titleMedium),
          for (final w in r.wins)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 20, color: AppColors.brandText(context)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(w, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
        if (r.muscles.isNotEmpty) ...[
          const SizedBox(height: 24),
          _Muscles(muscles: r.muscles),
        ],
        _History(history: history),
        const SizedBox(height: 20),
        Text('Escrito por IA con tus registros. Es orientativo.',
            style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  const _StatRow({required this.left, required this.right});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: 10),
            Expanded(child: right),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String detail;
  const _Stat({required this.label, required this.value, required this.detail});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 2),
          Text(detail, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Series efectivas por músculo frente al rango útil de 10 a 20 por semana.
class _Muscles extends StatelessWidget {
  final List<MuscleSets> muscles;
  const _Muscles({required this.muscles});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = muscles.fold(20, (m, e) => e.sets > m ? e.sets : m);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Series por músculo', style: theme.textTheme.titleMedium),
          Text('Entre 10 y 20 por semana es un buen rango para crecer.',
              style: theme.textTheme.bodySmall),
          for (final m in muscles)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(m.muscle, style: theme.textTheme.titleSmall)),
                      Text.rich(TextSpan(children: [
                        TextSpan(text: '${m.sets}', style: theme.textTheme.titleSmall),
                        TextSpan(
                            text: '  antes ${m.previousSets}', style: theme.textTheme.bodySmall),
                      ])),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: m.sets / max,
                      minHeight: 8,
                      color: m.sets >= 10 ? AppColors.primary : AppColors.warning,
                      backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.07),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  final List<WeeklyReport> history;
  const _History({required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text('Semanas anteriores', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        for (final h in history) ...[
          AppCard(
            onTap: () => Get.to(() => ReportScreen(past: h), preventDuplicates: false),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_week(h.weekStart), style: theme.textTheme.bodySmall),
                      Text(h.headline, style: theme.textTheme.titleSmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Aviso en Inicio cuando hay un resumen nuevo.
class ReportReadyCard extends StatelessWidget {
  const ReportReadyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ReportController>();
    final theme = Theme.of(context);
    return Obx(() {
      if (!c.shouldShow) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          color: AppColors.primary.withValues(alpha: 0.16),
          onTap: () => Get.to(() => const ReportScreen()),
          child: Row(
            children: [
              const Icon(Icons.insights_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tu resumen semanal está listo', style: theme.textTheme.titleSmall),
                    Text('Cómo te fue y qué ajustar esta semana.',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      );
    });
  }
}
