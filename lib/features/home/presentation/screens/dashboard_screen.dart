import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/core/services/notification_service.dart';
import 'package:fit_tracker_app/core/services/version_service.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_controller.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_screen.dart';
import 'package:fit_tracker_app/features/home/presentation/screens/main_screen.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/active_session_banner.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/profile_sheet.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/macro_summary.dart';
import 'package:fit_tracker_app/features/report/report_controller.dart';
import 'package:fit_tracker_app/features/report/report_screen.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/streak/presentation/widgets/streak_pills.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';
import 'package:fit_tracker_app/features/water/presentation/controllers/water_controller.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_section.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/training_session_controller.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';
import 'package:fit_tracker_app/features/workout/presentation/screens/streak_celebration_screen.dart';
import 'package:fit_tracker_app/features/workout/presentation/screens/training_session_screen.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/common/deload_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _activeSessionRoutineId;
  DateTime _refreshedAt = DateTime.now();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Al volver después de un rato, por ejemplo desde un aviso, los datos pueden ser de otro día.
    _lifecycle = AppLifecycleListener(onResume: () {
      if (DateTime.now().difference(_refreshedAt) < const Duration(minutes: 15)) return;
      setState(() {});
      _refresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresh();
      _welcome();
    });
    _checkForSavedSession();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Lo que puede aparecer al entrar, una cosa a la vez.
  Future<void> _welcome() async {
    final toured = await showAppTourIfNeeded(context);
    if (!mounted) return;
    await VersionService.checkAndPrompt(context);
    final push = Get.find<NotificationService>();
    if (await push.requestPermission()) unawaited(push.register());
    if (mounted && !toured) _offerBiometricIfNeeded();
  }

  Future<void> _checkForSavedSession() async {
    final id = await TrainingSessionController.getSavedRoutineId();
    if (id != null && mounted) setState(() => _activeSessionRoutineId = id);
  }

  Future<void> _resumeSession() async {
    final id = _activeSessionRoutineId;
    if (id == null) return;
    final wc = Get.find<WorkoutController>();
    final routine = wc.routines.firstWhereOrNull((r) => r.id == id);
    if (routine == null) {
      await TrainingSessionController.clearSavedSession();
      if (mounted) setState(() => _activeSessionRoutineId = null);
      return;
    }
    if (mounted) setState(() => _activeSessionRoutineId = null);

    final result = await Get.to<dynamic>(
      () => TrainingSessionScreen(routine: routine),
    );

    if (result is Map && mounted) {
      final sets = List<Map<String, dynamic>>.from(result['sets'] as List);
      final startTime = result['startTime'] as DateTime?;
      final streakData = wc.computeStreakData(routineId: routine.id);
      final userName = Get.find<AuthController>().userName.value;
      Get.to(() => StreakCelebrationScreen(
            streak: streakData.streak,
            trainedDaysThisWeek: streakData.trainedDays,
            userName: userName,
          ));
      unawaited(wc.completeRoutine(routine.id, sets, startTime));
    }
  }

  void _offerBiometricIfNeeded() {
    final auth = Get.find<AuthController>();
    if (!auth.isBiometricAvailable.value || auth.isBiometricEnabled.value) return;
    Get.dialog(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      title: const Text('Acceso biométrico'),
      content: const Text(
        '¿Quieres usar huella o Face ID para ingresar más rápido la próxima vez?',
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Ahora no')),
        TextButton(
          onPressed: () {
            Get.back();
            auth.setBiometricEnabled(true);
          },
          child: const Text('Activar',
              style: TextStyle(color: AppColors.primary)),
        ),
      ],
    ));
  }

  String get _greeting {
    final h = TimeOfDay.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  /// Carga todo al entrar (los controladores se crean antes de iniciar sesión).
  Future<void> _refresh() async {
    _refreshedAt = DateTime.now();
    final fitness = Get.find<FitnessController>();
    await Future.wait([
      fitness.loadProfile(),
      fitness.loadWeightLogs(),
      Get.find<WorkoutController>().loadWeeklyProgress(),
      Get.find<WaterController>().loadTodayWater(),
      Get.find<StreakController>().load(),
      Get.find<NutritionController>().load(),
      Get.find<CheckinController>().load(),
      Get.find<ReportController>().load(),
      Get.find<WorkoutController>().loadTrainingStatus(),
    ]);
  }

  void _goTo(int tab) => Get.find<MainNavController>().currentIndex.value = tab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (_activeSessionRoutineId != null)
              ActiveSessionBanner(
                onResume: _resumeSession,
                onDiscard: () async {
                  await TrainingSessionController.clearSavedSession();
                  if (mounted) setState(() => _activeSessionRoutineId = null);
                },
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    _header(theme),
                    const SizedBox(height: 14),
                    const StreakPills(),
                    const SizedBox(height: 18),
                    _profileReminder(),
                    const ReportReadyCard(),
                    const CheckinReminderCard(),
                    const DeloadCard(),
                    _trainingCard(theme),
                    const SizedBox(height: 12),
                    _nutritionCard(theme),
                    const SizedBox(height: 12),
                    const WaterSection(),
                    const SizedBox(height: 12),
                    _weightCard(theme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final date = DateFormat("EEEE d 'de' MMMM", 'es_ES').format(DateTime.now());
    return Obx(() {
      final name = Get.find<AuthController>().userName.value.split(' ').first;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${date[0].toUpperCase()}${date.substring(1)}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 2),
          Text('$_greeting, $name', style: theme.textTheme.headlineMedium),
        ],
      );
    });
  }

  Widget _profileReminder() => Obx(() {
        final missing = Get.find<NutritionController>().missingProfile;
        if (missing.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            color: AppColors.primary.withValues(alpha: 0.16),
            onTap: () async {
              await showProfileSheet(context);
              await Get.find<NutritionController>().load();
            },
            child: const Row(
              children: [
                Icon(Icons.person_add_alt_rounded),
                SizedBox(width: 12),
                Expanded(
                    child: Text('Completa tu perfil para personalizar tu dieta y tu IMC.')),
                Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        );
      });

  Widget _cardTitle(ThemeData theme, String title, String action, int tab) => Row(
        children: [
          Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          TextButton(onPressed: () => _goTo(tab), child: Text(action)),
        ],
      );

  Widget _trainingCard(ThemeData theme) {
    final workout = Get.find<WorkoutController>();
    const days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final today = DateTime.now().weekday;
    return AppCard(
      child: Obx(() {
        final trained = workout.weeklyProgress.values.where((v) => v).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardTitle(theme, 'Entrenamiento', 'Ver rutinas', MainNavController.train),
            Text(
              trained == 0
                  ? 'Aún no entrenas esta semana'
                  : '$trained ${trained == 1 ? 'entrenamiento' : 'entrenamientos'} esta semana',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final done = workout.weeklyProgress[i + 1] ?? false;
                // Se encogen en teléfonos angostos en vez de salirse de la tarjeta.
                return Flexible(
                  child: Container(
                    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? AppColors.primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.06),
                      border: i + 1 == today
                          ? Border.all(color: AppColors.primaryStrong, width: 2)
                          : null,
                    ),
                    child: done
                        ? const Icon(Icons.check_rounded,
                            size: 18, color: AppColors.onPrimary)
                        : Text(days[i], style: theme.textTheme.labelMedium),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => _goTo(MainNavController.train),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Empezar a entrenar'),
            ),
          ],
        );
      }),
    );
  }

  Widget _nutritionCard(ThemeData theme) {
    final nutrition = Get.find<NutritionController>();
    return AppCard(
      child: Obx(() {
        final day = nutrition.day.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cardTitle(theme, 'Nutrición de hoy', 'Ver más', MainNavController.nutrition),
            const SizedBox(height: 8),
            if (day != null)
              MacroSummary(totals: day.totals, targets: day.targets)
            else
              Text('Registra tus comidas con una foto.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => showAddMealSheet(context),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Registrar comida'),
            ),
          ],
        );
      }),
    );
  }

  Widget _weightCard(ThemeData theme) {
    final fitness = Get.find<FitnessController>();
    return AppCard(
      onTap: () => _goTo(MainNavController.progress),
      child: Obx(() {
        final weight = fitness.weight.value;
        final bmi = fitness.bmi.value;
        final rate = fitness.trend?.weeklyRate;
        final rateText = rate == null
            ? null
            : '${rate < -0.05 ? '−' : rate > 0.05 ? '+' : ''}${rate.abs().toStringAsFixed(1).replaceAll('.', ',')} kg/semana';
        return Row(
          children: [
            const Icon(Icons.monitor_weight_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(weight != null ? '${weight.toStringAsFixed(1)} kg' : 'Sin registro',
                      style: theme.textTheme.titleMedium),
                  Text(
                    rateText ??
                        (bmi != null
                            ? 'IMC ${bmi.toStringAsFixed(1)} · ${fitness.bmiCategory}'
                            : 'Peso actual'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        );
      }),
    );
  }
}
