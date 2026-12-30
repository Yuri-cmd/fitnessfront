import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fit_tracker_app/core/theme/app_theme.dart';
import 'package:fit_tracker_app/core/widgets/confetti.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/streak/presentation/controllers/streak_controller.dart';
import 'package:fit_tracker_app/features/workout/domain/lifted_weight.dart';
import 'package:fit_tracker_app/features/workout/domain/streak_milestones.dart';
import 'package:fit_tracker_app/features/workout/domain/week_activity.dart';
import 'package:fit_tracker_app/features/workout/presentation/controllers/workout_controller.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/app_badge.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_painter.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/lifted_card.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/milestone_bar.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/streak_bottom_actions.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/streak_number.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/week_activity_card.dart';

/// Celebra el entrenamiento recién terminado, sin esperar a que se guarde.
void showStreakCelebration(List<Map<String, dynamic>> sets) {
  final streak = Get.find<StreakController>();
  final planned = streak.trainingDays.length;
  final now = DateTime.now();
  Get.to(
    () => StreakCelebrationScreen(
      from: streak.workoutStreak.value,
      streak: streak.afterWorkout,
      best: streak.bestWorkoutStreak.value,
      trainedDaysThisWeek: trainedDaysThisWeek(Get.find<WorkoutController>().workoutLogs, now),
      weeklyGoal: planned == 0 ? null : planned,
      today: now.weekday,
      lifted: liftedKg(sets),
      userName: Get.find<AuthController>().userName.value,
    ),
    transition: Transition.fadeIn,
    duration: const Duration(milliseconds: 350),
  );
}

class StreakCelebrationScreen extends StatefulWidget {
  /// La racha antes de este entrenamiento. Igual a [streak] si hoy ya había entrenado.
  final int from;
  final int streak;

  /// La mejor racha hasta ahora.
  final int best;
  final List<bool> trainedDaysThisWeek;

  /// Días que toca entrenar por semana. `null` si el usuario no los eligió.
  final int? weeklyGoal;

  /// Día de la semana: 1 es lunes.
  final int today;

  /// Kilos movidos en la sesión.
  final double lifted;
  final String userName;

  const StreakCelebrationScreen({
    super.key,
    required this.from,
    required this.streak,
    this.best = 0,
    required this.trainedDaysThisWeek,
    this.weeklyGoal,
    required this.today,
    this.lifted = 0,
    required this.userName,
  });

  @override
  State<StreakCelebrationScreen> createState() => _StreakCelebrationScreenState();
}

class _StreakCelebrationScreenState extends State<StreakCelebrationScreen>
    with SingleTickerProviderStateMixin {
  static const _background = Color(0xFF0D0E0A);
  static const _fade = 20.0;

  // En qué segundo entra cada cosa, a partir del golpe.
  static const _barAt = FireMotion.impact + 0.5;
  static const _weekAt = FireMotion.impact + 0.9;
  static const _confettiTime = 3.4;
  late final _trained = widget.trainedDaysThisWeek.where((d) => d).length;
  late final _todayAt = _weekAt + WeekActivityCard.todayAt(_trained);
  late final _liftedAt = _todayAt + 0.45;
  late final _end = _liftedAt + LiftedCard.countedAt + 1;

  late final _counted = widget.streak > widget.from;
  late final _special = _counted && isMilestone(widget.streak);
  late final _colors = FlameColors.forStreak(widget.streak);
  late final _fire = FireMotion(embers: widget.from == 0 ? 0 : 0.4);
  late final Ticker _ticker;

  /// Reloj de la entrada: se detiene al terminar, mientras el fuego sigue.
  final _intro = ValueNotifier(0.0);
  bool _skipIntro = false;

  /// Lo que pasa en momentos exactos, en orden.
  late final _cues = <(double, VoidCallback)>[
    (
      FireMotion.impact,
      () {
        HapticFeedback.heavyImpact();
        _fire.blow();
        if (_special) _confettiSince = _fire.now;
      },
    ),
    (
      _todayAt,
      () {
        HapticFeedback.mediumImpact();
        if (_counted && _trained == widget.weeklyGoal) _confettiSince ??= _fire.now;
      },
    ),
    if (widget.lifted > 0) (_liftedAt + LiftedCard.countedAt, HapticFeedback.lightImpact),
  ];

  double? _confettiSince;
  ui.FragmentShader? _flame;
  bool? _still;

  final _shareKey = GlobalKey();
  final _captureKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _loadFlame();
  }

  /// Sin el shader quedan el resplandor y las chispas, así que la pantalla no lo espera.
  Future<void> _loadFlame() async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/flame.frag');
      if (mounted) setState(() => _flame = program.fragmentShader());
    } catch (e) {
      debugPrint('No se pudo cargar la llama: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still != null) return;
    final still = _still =
        MediaQuery.disableAnimationsOf(context) ||
        View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
    if (still) {
      _fire.advance(_end);
      _intro.value = _end;
    } else {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _fire.dispose();
    _intro.dispose();
    _flame?.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    _fire.advance(now);
    _intro.value = _skipIntro ? _end : min(now, _end);
    while (_cues.isNotEmpty && now >= _cues.first.$1) {
      _cues.removeAt(0).$2();
    }
  }

  void _blow() {
    if (_still! || _fire.now < FireMotion.impact) return;
    HapticFeedback.lightImpact();
    _fire.blow();
  }

  /// El golpe sacude la pantalla un instante.
  Offset _shake(double t) {
    final age = t - FireMotion.impact;
    return age < 0 ? Offset.zero : Offset(sin(70 * age), cos(55 * age)) * (9 * exp(-9 * age));
  }

  Future<void> _share() async {
    final box = _shareKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.fromCenter(center: Offset(Get.width / 2, Get.height - 80), width: 56, height: 56);
    final text = _buildShareText();
    // La imagen sale completa aunque la entrada vaya a medias.
    _skipIntro = true;
    await WidgetsBinding.instance.endOfFrame;
    try {
      final ctx = _captureKey.currentContext;
      final boundary = ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        Share.share(text, sharePositionOrigin: origin);
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final file = File('${Directory.systemTemp.path}/powerstack_racha.png');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)], text: text, sharePositionOrigin: origin);
    } catch (_) {
      Share.share(text, sharePositionOrigin: origin);
    }
  }

  String _buildShareText() {
    final s = widget.streak;
    final thing = lighterThan(widget.lifted);
    return '💪 ¡Completé mi entrenamiento de hoy!\n'
        '🔥 $s ${s == 1 ? 'día' : 'días'} de racha\n'
        '${widget.lifted > 0 ? '🏋️ Moví ${kilos(widget.lifted)}${thing == null ? '' : ', más que ${thing.name} ${thing.emoji}'}\n' : ''}'
        '\nEntrenando con Power Stack';
  }

  @override
  Widget build(BuildContext context) {
    // Siempre oscura: el fuego necesita la noche.
    return Theme(
      data: AppTheme.darkTheme,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: _background,
          body: Stack(
            children: [
              SafeArea(
                top: false, // El resplandor llega hasta arriba.
                child: Column(
                  children: [
                    Expanded(
                      // En teléfonos bajos o con letra grande se desplaza en vez de cortarse.
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              child: GestureDetector(
                                onTap: _blow,
                                excludeFromSemantics: true,
                                child: RepaintBoundary(
                                  key: _captureKey,
                                  child: ColoredBox(
                                    color: _background,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minHeight: box.maxHeight),
                                      child: IntrinsicHeight(
                                        child: _scene(MediaQuery.paddingOf(context).top),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Lo que sigue más abajo se desvanece antes de los botones.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: _fade,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [_background.withValues(alpha: 0), _background],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: _intro,
                      builder: (_, t, child) =>
                          Opacity(opacity: phase(t, FireMotion.impact + 0.2, 0.4), child: child),
                      child: StreakBottomActions(
                        shareKey: _shareKey,
                        onShare: _share,
                        userName: widget.userName,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _ConfettiPainter(_fire, () => _confettiSince)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scene(double top) {
    final streak = widget.streak;
    final label = streak == 1 ? 'día de racha' : 'días de racha';
    final phrase = streakPhrase(
      streak,
      counted: _counted,
      best: streak >= 3 && streak >= widget.best,
    );
    return ValueListenableBuilder(
      valueListenable: _intro,
      builder: (_, t, _) => Transform.translate(
        offset: _shake(t),
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, top, 24, _fade),
          child: Column(
            children: [
              const SizedBox(height: 40, child: AppBadge()),
              // La llama toma lo que dejan libre los textos y las tarjetas.
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 120, minWidth: double.infinity),
                  child: CustomPaint(
                    painter: FirePainter(
                      fire: _fire,
                      flame: _flame,
                      colors: _colors,
                      rays: _special,
                    ),
                  ),
                ),
              ),
              Semantics(
                container: true,
                liveRegion: true,
                label: '$streak $label. $phrase',
                excludeSemantics: true,
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: StreakNumber(
                        from: widget.from,
                        streak: streak,
                        time: t - FireMotion.impact,
                        glow: _colors.outer,
                      ),
                    ),
                    _rise(
                      phase(t, FireMotion.impact + 0.12, 0.35, Curves.easeOutCubic),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _rise(
                      phase(t, FireMotion.impact + 0.3, 0.35, Curves.easeOutCubic),
                      Text(
                        phrase,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _colors.mid,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              MilestoneBar(from: widget.from, streak: streak, flame: _colors, time: t - _barAt),
              const SizedBox(height: 16),
              WeekActivityCard(
                trainedDays: widget.trainedDaysThisWeek,
                goal: widget.weeklyGoal,
                today: widget.today,
                flame: _colors,
                time: t - _weekAt,
              ),
              if (widget.lifted > 0) ...[
                const SizedBox(height: 12),
                LiftedCard(kg: widget.lifted, time: t - _liftedAt),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _rise(double shown, Widget child) => Opacity(
    opacity: shown,
    child: Transform.translate(offset: Offset(0, 16 * (1 - shown)), child: child),
  );
}

class _ConfettiPainter extends CustomPainter {
  final FireMotion fire;
  final double? Function() since;

  _ConfettiPainter(this.fire, this.since) : super(repaint: fire);

  @override
  void paint(Canvas canvas, Size size) {
    final start = since();
    if (start == null) return;
    final progress = (fire.now - start) / _StreakCelebrationScreenState._confettiTime;
    if (progress < 1) paintConfetti(canvas, size, progress, pieces: 110, scale: 1.6);
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
