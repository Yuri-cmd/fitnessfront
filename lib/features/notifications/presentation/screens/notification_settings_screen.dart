import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fit_tracker_app/core/services/notification_service.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/notifications/presentation/controllers/notification_settings_controller.dart';
import 'package:fit_tracker_app/features/notifications/presentation/widgets/notification_section_card.dart';
import 'package:fit_tracker_app/features/notifications/presentation/widgets/time_pill.dart';

Future<void> _pickTime(
  BuildContext ctx,
  TimeOfDay initial,
  void Function(TimeOfDay) onPicked,
) async {
  final picked = await showTimePicker(
    context: ctx,
    initialTime: initial,
    builder: (ctx2, child) => MediaQuery(
      data: MediaQuery.of(ctx2).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  if (picked != null) onPicked(picked);
}

/// Página de la app en Ajustes de iOS.
Future<void> _openSystemSettings() => launchUrl(Uri.parse('app-settings:'));

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  final c = Get.find<NotificationSettingsController>();
  final _push = Get.find<NotificationService>();
  late final AppLifecycleListener _lifecycle;
  bool _allowed = true;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    // Al volver de Ajustes el permiso puede haber cambiado.
    _lifecycle = AppLifecycleListener(onResume: _checkPermission);
    _checkPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) => c.load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final allowed = await _push.isAllowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  Future<void> _sendTest() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _testing = true);
    final result = await _push.sendTest();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _allowed = result != PushTestResult.denied;
    });
    messenger.showSnackBar(SnackBar(
      content: Text(switch (result) {
        PushTestResult.sent => 'Aviso enviado: te llegará en unos segundos.',
        PushTestResult.denied => 'Los avisos están desactivados en Ajustes.',
        PushTestResult.failed =>
          'No se pudo enviar. Revisa tu internet e inténtalo de nuevo.',
      }),
    ));
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await c.save();
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Tus avisos quedaron guardados.' : 'No se pudo guardar. Inténtalo de nuevo.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          Obx(() {
            if (c.isLoading.value || c.loadFailed.value) return const SizedBox.shrink();
            return TextButton(
              onPressed: c.isSaving.value ? null : _save,
              child: Text(c.isSaving.value ? 'Guardando…' : 'Guardar'),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (c.loadFailed.value) {
          return EmptyStateView(
            icon: Icons.cloud_off_rounded,
            title: 'No pudimos cargar tus avisos',
            subtitle: 'Revisa tu conexión.',
            action: TextButton(onPressed: c.load, child: const Text('Reintentar')),
          );
        }
        final workoutEnabled = c.workoutEnabled.value;
        final workoutTime = c.workoutTime.value;
        final waterEnabled = c.waterEnabled.value;
        final waterTimes = c.waterTimes.toList();
        final waterGoal = c.waterGoal.value;
        final morningEnabled = c.morningEnabled.value;
        final morningTime = c.morningTime.value;
        final eveningEnabled = c.eveningEnabled.value;
        final eveningTime = c.eveningTime.value;
        final birthdayEnabled = c.birthdayEnabled.value;
        final trainingDays = c.trainingDays.toSet();
        final weighInEnabled = c.weighInEnabled.value;
        final weighInTime = c.weighInTime.value;
        final mealEnabled = c.mealEnabled.value;
        final mealTime = c.mealTime.value;
        final weeklyReportEnabled = c.weeklyReportEnabled.value;
        final checkinEnabled = c.checkinEnabled.value;

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!_allowed) ...[const _PermissionCard(), const SizedBox(height: 20)],
            _WorkoutSection(
              enabled: workoutEnabled,
              time: workoutTime,
              onEnabledChanged: c.setWorkoutEnabled,
              onTimePicked: c.setWorkoutTime,
              days: trainingDays,
              onDayToggled: c.toggleTrainingDay,
            ),
            const SizedBox(height: 20),
            _MotivationSection(
              icon: Icons.monitor_weight_outlined,
              color: AppColors.supersetAccent,
              title: 'Pesarte en la mañana',
              subtitle: 'Solo si llevas un par de días sin registrar tu peso',
              switchLabel: 'Activar recordatorio',
              enabled: weighInEnabled,
              time: weighInTime,
              onEnabledChanged: c.setWeighInEnabled,
              onTimePicked: c.setWeighInTime,
            ),
            const SizedBox(height: 20),
            _MotivationSection(
              icon: Icons.restaurant_rounded,
              color: AppColors.warning,
              title: 'Registrar tus comidas',
              subtitle: 'Solo si a esa hora aún no registraste ninguna',
              switchLabel: 'Activar recordatorio',
              enabled: mealEnabled,
              time: mealTime,
              onEnabledChanged: c.setMealEnabled,
              onTimePicked: c.setMealTime,
            ),
            const SizedBox(height: 20),
            _SwitchSection(
              icon: Icons.photo_camera_outlined,
              color: AppColors.secondary,
              title: 'Control semanal con fotos',
              subtitle: 'A las 09:00 del día en que toca repetir tus fotos',
              switchLabel: 'Avisarme cuando toque',
              enabled: checkinEnabled,
              onChanged: c.setCheckinEnabled,
            ),
            const SizedBox(height: 20),
            _SwitchSection(
              icon: Icons.insights_rounded,
              color: AppColors.primary,
              title: 'Resumen semanal',
              subtitle: 'Los lunes a las 08:00, si registraste actividad',
              switchLabel: 'Avisarme cuando esté listo',
              enabled: weeklyReportEnabled,
              onChanged: c.setWeeklyReportEnabled,
            ),
            const SizedBox(height: 20),
            _WaterSection(
              enabled: waterEnabled,
              times: waterTimes,
              goal: waterGoal,
              onEnabledChanged: c.setWaterEnabled,
              onTimeChanged: c.setWaterTime,
              onTimeAdded: c.addWaterTime,
              onTimeRemoved: c.removeWaterTime,
              onGoalChanged: c.setWaterGoal,
            ),
            const SizedBox(height: 20),
            _MotivationSection(
              icon: Icons.wb_sunny_rounded,
              color: AppColors.warning,
              title: 'Motivación mañanera',
              subtitle: 'Una frase para arrancar el día con energía',
              switchLabel: 'Activar motivación matutina',
              enabled: morningEnabled,
              time: morningTime,
              onEnabledChanged: c.setMorningEnabled,
              onTimePicked: c.setMorningTime,
            ),
            const SizedBox(height: 20),
            _MotivationSection(
              icon: Icons.nightlight_round,
              color: AppColors.supersetAccent,
              title: 'Motivación nocturna',
              subtitle: 'Te felicitamos si entrenaste, te animamos si no',
              switchLabel: 'Activar motivación nocturna',
              enabled: eveningEnabled,
              time: eveningTime,
              onEnabledChanged: c.setEveningEnabled,
              onTimePicked: c.setEveningTime,
            ),
            const SizedBox(height: 20),
            _SwitchSection(
              icon: Icons.cake_rounded,
              color: Colors.pink,
              title: 'Felicitación de cumpleaños',
              subtitle: 'Te mandamos un saludo especial en tu día',
              switchLabel: 'Activar felicitación',
              enabled: birthdayEnabled,
              onChanged: c.setBirthdayEnabled,
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: _testing ? null : _sendTest,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(_testing ? 'Enviando…' : 'Enviar notificación de prueba'),
            ),
            const SizedBox(height: 16),
            Text(
              'Las horas usan la zona horaria de tu teléfono.',
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        );
      }),
    );
  }
}

// ── Sections ──────────────────────────────────────────────────────────────────

/// Con el permiso de iOS rechazado ningún interruptor de esta pantalla tiene efecto.
class _PermissionCard extends StatelessWidget {
  const _PermissionCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      color: AppColors.warning.withValues(alpha: 0.16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_off_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Los avisos están desactivados', style: theme.textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Actívalos en Ajustes para recibir tus recordatorios.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          const OutlinedButton(onPressed: _openSystemSettings, child: Text('Abrir Ajustes')),
        ],
      ),
    );
  }
}

class _WorkoutSection extends StatelessWidget {
  final bool enabled;
  final TimeOfDay time;
  final void Function(bool) onEnabledChanged;
  final void Function(TimeOfDay) onTimePicked;
  final Set<int> days;
  final void Function(int) onDayToggled;

  const _WorkoutSection({
    required this.enabled,
    required this.time,
    required this.onEnabledChanged,
    required this.onTimePicked,
    required this.days,
    required this.onDayToggled,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationSectionCard(
      icon: Icons.fitness_center_rounded,
      color: AppColors.primary,
      title: 'Recordatorio de entrenamiento',
      subtitle: 'Te notificamos si no has entrenado a la hora elegida',
      child: Column(children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Activar recordatorio'),
          value: enabled,
          activeThumbColor: AppColors.primary,
          onChanged: onEnabledChanged,
        ),
        if (enabled) ...[
          const Divider(height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hora del recordatorio'),
            trailing: TimePill(
                label: NotificationSettingsController.formatTime(time),
                color: AppColors.primary),
            onTap: () => _pickTime(context, time, onTimePicked),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              days.isEmpty ? 'Días de entrenamiento: todos' : 'Días de entrenamiento',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, name) in const [
                'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
              ].indexed)
                _DayButton(
                  name: name,
                  selected: days.contains(i + 1),
                  onTap: () => onDayToggled(i + 1),
                ),
            ],
          ),
        ],
      ]),
    );
  }
}

class _WaterSection extends StatelessWidget {
  final bool enabled;
  final List<TimeOfDay> times;
  final int goal;
  final void Function(bool) onEnabledChanged;
  final void Function(int, TimeOfDay) onTimeChanged;
  final void Function(TimeOfDay) onTimeAdded;
  final void Function(int) onTimeRemoved;
  final void Function(int) onGoalChanged;

  const _WaterSection({
    required this.enabled,
    required this.times,
    required this.goal,
    required this.onEnabledChanged,
    required this.onTimeChanged,
    required this.onTimeAdded,
    required this.onTimeRemoved,
    required this.onGoalChanged,
  });

  String _waterLabel(int hour) {
    if (hour < 12) return 'Mañana';
    if (hour < 18) return 'Tarde';
    return 'Noche';
  }

  @override
  Widget build(BuildContext context) {
    return NotificationSectionCard(
      icon: Icons.water_drop_rounded,
      color: AppColors.secondary,
      title: 'Recordatorios de agua',
      subtitle: 'Te avisamos a las horas que configures',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activar recordatorios'),
            value: enabled,
            activeThumbColor: AppColors.secondary,
            onChanged: onEnabledChanged,
          ),
          if (enabled) ...[
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Meta diaria',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        letterSpacing: 0.1)),
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => onGoalChanged(goal - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                      color: AppColors.secondary,
                      visualDensity: VisualDensity.compact,
                    ),
                    Text('$goal vasos',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    IconButton(
                      onPressed: () => onGoalChanged(goal + 1),
                      icon: const Icon(Icons.add_circle_outline),
                      color: AppColors.secondary,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Horarios',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    letterSpacing: 0.1)),
            const SizedBox(height: 10),
            ...List.generate(times.length, (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    GestureDetector(
                      onTap: () => _pickTime(context, times[i],
                          (t) => onTimeChanged(i, t)),
                      child: TimePill(
                          label: NotificationSettingsController.formatTime(
                              times[i]),
                          color: AppColors.secondary),
                    ),
                    const SizedBox(width: 10),
                    Text(_waterLabel(times[i].hour),
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const Spacer(),
                    if (times.length > 1)
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        color: Colors.red.shade300,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onTimeRemoved(i),
                      ),
                  ]),
                )),
            if (times.length < 6)
              TextButton.icon(
                onPressed: () =>
                    _pickTime(context, TimeOfDay.now(), onTimeAdded),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Agregar horario'),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondary),
              ),
          ],
        ],
      ),
    );
  }
}

class _MotivationSection extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String switchLabel;
  final bool enabled;
  final TimeOfDay time;
  final void Function(bool) onEnabledChanged;
  final void Function(TimeOfDay) onTimePicked;

  const _MotivationSection({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.switchLabel,
    required this.enabled,
    required this.time,
    required this.onEnabledChanged,
    required this.onTimePicked,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationSectionCard(
      icon: icon,
      color: color,
      title: title,
      subtitle: subtitle,
      child: Column(children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(switchLabel),
          value: enabled,
          activeThumbColor: color,
          onChanged: onEnabledChanged,
        ),
        if (enabled) ...[
          const Divider(height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hora de envío'),
            trailing: TimePill(
                label: NotificationSettingsController.formatTime(time),
                color: color),
            onTap: () => _pickTime(context, time, onTimePicked),
          ),
        ],
      ]),
    );
  }
}

class _DayButton extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _DayButton({required this.name, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primary : scheme.onSurface.withValues(alpha: 0.06),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Text(
                name[0],
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.onPrimary : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchSection extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String switchLabel;
  final bool enabled;
  final void Function(bool) onChanged;

  const _SwitchSection({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.switchLabel,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationSectionCard(
      icon: icon,
      color: color,
      title: title,
      subtitle: subtitle,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(switchLabel),
        value: enabled,
        activeThumbColor: color,
        onChanged: onChanged,
      ),
    );
  }
}
