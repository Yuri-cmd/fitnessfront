import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_service.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_controller.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_form_screen.dart';

String _date(DateTime d) => DateFormat("d 'de' MMMM", 'es_ES').format(d);
String _kg(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} kg';

/// Pestaña «Fotos» de Progreso: resultado del último control, comparación e historial.
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key});

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  final c = Get.find<CheckinController>();

  @override
  void initState() {
    super.initState();
    if (c.status.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = c.status.value;
      if (s == null) {
        if (c.isLoading.value) return const Center(child: CircularProgressIndicator());
        return EmptyStateView(
          icon: Icons.cloud_off_rounded,
          title: 'No pudimos cargar tus controles',
          subtitle: 'Revisa tu conexión.',
          action: TextButton(onPressed: c.load, child: const Text('Reintentar')),
        );
      }
      if (s.blockedCode == 'minor' && s.checkins.isEmpty) {
        return const EmptyStateView(
          icon: Icons.lock_outline_rounded,
          title: 'Solo para mayores de 18 años',
          subtitle: 'Sigue tu avance en Peso y Medidas.',
        );
      }
      return RefreshIndicator(
        onRefresh: c.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            _NextCard(status: s),
            if (s.checkins.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ResultCard(checkin: s.checkins.first),
              const SizedBox(height: 12),
              _CompareCard(
                  key: ValueKey('${s.checkins.first.id}-${s.checkins.length}'),
                  checkins: s.checkins),
              const SizedBox(height: 24),
              Text('Historial', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              for (final item in s.checkins) ...[
                _HistoryRow(checkin: item),
                const SizedBox(height: 8),
              ],
            ],
          ],
        ),
      );
    });
  }
}

class _NextCard extends StatelessWidget {
  final CheckinStatus status;
  const _NextCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = status.checkins.isEmpty;
    if (!status.canCheckIn) {
      return AppCard(
        child: Row(
          children: [
            Icon(Icons.event_available_rounded, color: AppColors.brandText(context)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Próximo control: ${status.nextDueAt == null ? 'en una semana' : _date(status.nextDueAt!)}',
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(first ? 'Tu primer control' : 'Toca tu control semanal',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            first
                ? 'Registra tu peso y 3 fotos: frente, lado y espalda. Será tu punto de partida, y '
                    'desde la próxima semana la IA calificará tu avance.'
                : 'Peso y 3 fotos: la IA los compara con tu control anterior y califica tu avance.',
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => openCheckinForm(context),
            icon: const Icon(Icons.photo_camera_rounded),
            label: const Text('Hacer mi control'),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatefulWidget {
  final Checkin checkin;
  const _ResultCard({required this.checkin});

  @override
  State<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<_ResultCard> {
  bool _busy = false;
  String? _error;

  Future<void> _retry() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await Get.find<CheckinController>().analyze(widget.checkin.id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = widget.checkin.analysis;
    if (a == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Análisis pendiente', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(_error ?? 'Tus fotos y tu peso están guardados. La IA no estaba disponible.',
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _busy ? null : _retry,
              child: Text(_busy ? 'Analizando…' : 'Analizar ahora'),
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: _AnalysisView(checkin: widget.checkin, analysis: a),
    );
  }
}

class _AnalysisView extends StatelessWidget {
  final Checkin checkin;
  final CheckinAnalysis analysis;
  const _AnalysisView({required this.checkin, required this.analysis});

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
                        ? '${_date(checkin.createdAt)} · ${_kg(checkin.weight)}'
                        : '${_kg(checkin.weight)} (${change > 0 ? '+' : change < 0 ? '−' : ''}${_kg(change.abs())} en $days ${days == 1 ? 'día' : 'días'})',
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

/// Compara dos controles de cualquier fecha, vista por vista.
class _CompareCard extends StatefulWidget {
  final List<Checkin> checkins;
  const _CompareCard({super.key, required this.checkins});

  @override
  State<_CompareCard> createState() => _CompareCardState();
}

class _CompareCardState extends State<_CompareCard> {
  PhotoView _view = PhotoView.front;

  /// Control con el que se compara; por defecto, el anterior.
  late Checkin? _before = widget.checkins.length > 1 ? widget.checkins[1] : null;
  late Checkin _after = widget.checkins.first;

  /// Elige la fecha de un lado; el más antiguo siempre queda como «antes».
  Future<void> _pick({required bool before}) async {
    final current = before ? _before : _after;
    final other = before ? _after : _before;
    final picked = await showModalBottomSheet<Checkin>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Elige una fecha', style: Theme.of(sheet).textTheme.titleLarge),
          ),
          for (final item in widget.checkins)
            ListTile(
              enabled: item.id != other?.id,
              selected: item.id == current?.id,
              title: Text(_date(item.createdAt)),
              subtitle: Text(_kg(item.weight)),
              trailing: item.id == current?.id ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(sheet, item),
            ),
        ],
      ),
    );
    if (picked == null || other == null || !mounted) return;
    setState(() {
      final pickedIsOlder = picked.createdAt.isBefore(other.createdAt);
      _before = pickedIsOlder ? picked : other;
      _after = pickedIsOlder ? other : picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPick = widget.checkins.length > 2;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_before == null ? 'Tus fotos' : 'Antes y ahora', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final v in PhotoView.values)
                ChoiceChip(
                  label: Text(v.label),
                  selected: v == _view,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _view = v),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_before != null) ...[
                Expanded(
                    child: _Photo(
                        checkin: _before!,
                        view: _view,
                        onPickDate: canPick ? () => _pick(before: true) : null)),
                const SizedBox(width: 10),
              ],
              Expanded(
                  child: _Photo(
                      checkin: _after,
                      view: _view,
                      onPickDate: canPick ? () => _pick(before: false) : null)),
              if (_before == null) const Spacer(),
            ],
          ),
          if (canPick) ...[
            const SizedBox(height: 6),
            Text('Toca una fecha para comparar otros controles.', style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final Checkin checkin;
  final PhotoView view;
  final VoidCallback? onPickDate;
  const _Photo({required this.checkin, required this.view, this.onPickDate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = Image.network(
      CheckinService.photoUrl(checkin.id, view),
      headers: Get.find<CheckinController>().photoHeaders,
      fit: BoxFit.cover,
      width: double.infinity,
      semanticLabel: 'Foto de ${view.label.toLowerCase()} del ${_date(checkin.createdAt)}',
      errorBuilder: (_, __, ___) => Icon(Icons.image_not_supported_outlined,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
    );
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Material(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialog) => Dialog.fullscreen(
                  backgroundColor: Colors.black,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: InteractiveViewer(
                          child: Image.network(
                            CheckinService.photoUrl(checkin.id, view),
                            headers: Get.find<CheckinController>().photoHeaders,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      SafeArea(
                        child: IconButton(
                          tooltip: 'Cerrar',
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(dialog),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: image,
            ),
          ),
        ),
        if (onPickDate == null) ...[
          const SizedBox(height: 6),
          Text(_date(checkin.createdAt), style: theme.textTheme.bodySmall),
        ] else
          TextButton(
            onPressed: onPickDate,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                    child: Text(_date(checkin.createdAt),
                        maxLines: 1, overflow: TextOverflow.ellipsis)),
                const Icon(Icons.arrow_drop_down_rounded),
              ],
            ),
          ),
        Text(_kg(checkin.weight), style: theme.textTheme.titleSmall),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Checkin checkin;
  const _HistoryRow({required this.checkin});

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Borrar este control?'),
        content: const Text('Se eliminan sus 3 fotos y su análisis. No se puede deshacer. '
            'El peso queda en tu historial.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Borrar', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await Get.find<CheckinController>().delete(checkin.id);
    if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = checkin.analysis;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
      onTap: a == null
          ? null
          : () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                builder: (_) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: _AnalysisView(checkin: checkin, analysis: a),
                ),
              ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_date(checkin.createdAt), style: theme.textTheme.titleSmall),
                Text(_kg(checkin.weight), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            a == null ? 'Pendiente' : a.score == null ? 'Inicio' : '${a.score}/10',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          IconButton(
            tooltip: 'Borrar control',
            icon: const Icon(Icons.delete_outline, color: Colors.grey),
            onPressed: () => _delete(context),
          ),
        ],
      ),
    );
  }
}

/// Aviso en Inicio cuando toca el control semanal.
class CheckinReminderCard extends StatelessWidget {
  const CheckinReminderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CheckinController>();
    final theme = Theme.of(context);
    return Obx(() {
      if (!c.shouldRemind) return const SizedBox.shrink();
      final first = c.status.value!.checkins.isEmpty;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          color: AppColors.primary.withValues(alpha: 0.16),
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.photo_camera_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(first ? 'Empieza tu control semanal' : 'Toca tu control semanal',
                            style: theme.textTheme.titleSmall),
                        Text('Tu peso y 3 fotos para calificar tu avance.',
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: c.snooze, child: const Text('Ahora no')),
                  TextButton(
                    onPressed: () => openCheckinForm(context),
                    child: const Text('Hacer control'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}
