import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/constants/app_constants.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/home/presentation/screens/main_screen.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/profile_sheet.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';

/// Elementos de la app que el recorrido señala; cada pantalla marca el suyo.
abstract final class TourTargets {
  static final navBar = GlobalKey(debugLabel: 'tour: barra inferior');
  static final newRoutine = GlobalKey(debugLabel: 'tour: nueva rutina');
  static final addMeal = GlobalKey(debugLabel: 'tour: registrar comida');
  static final photosTab = GlobalKey(debugLabel: 'tour: pestaña Fotos');
  static final profile = GlobalKey(debugLabel: 'tour: mis datos');
}

/// Muestra el recorrido a quien entra por primera vez. Devuelve si se mostró.
Future<bool> showAppTourIfNeeded(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(AppConstants.tourSeenKey) == true || !context.mounted) return false;
  await showAppTour(context, welcome: true);
  return true;
}

/// Recorre las secciones de la app. Con [welcome] empieza con el saludo inicial.
Future<void> showAppTour(BuildContext context, {bool welcome = false}) async {
  final completeProfile = await Navigator.of(context, rootNavigator: true).push<bool>(
    PageRouteBuilder(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _AppTour(welcome: welcome),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(AppConstants.tourSeenKey, true);
  if (completeProfile == true && context.mounted) {
    await showProfileSheet(context);
    await Get.find<NutritionController>().load();
  }
  Get.find<MainNavController>().currentIndex.value = MainNavController.home;
}

class _Step {
  final IconData icon;
  final String title;
  final String body;
  final int tab;
  final GlobalKey? target;

  /// Pestaña interna que se abre, si el objetivo está en una barra de pestañas.
  final int? innerTab;

  const _Step({
    required this.icon,
    required this.title,
    required this.body,
    required this.tab,
    this.target,
    this.innerTab,
  });
}

class _AppTour extends StatefulWidget {
  final bool welcome;
  const _AppTour({required this.welcome});

  @override
  State<_AppTour> createState() => _AppTourState();
}

class _AppTourState extends State<_AppTour> {
  late final List<_Step> _steps = [
    if (widget.welcome)
      _Step(
        icon: Icons.waving_hand_rounded,
        title: 'Te damos la bienvenida, '
            '${Get.find<AuthController>().userName.value.split(' ').first}',
        body: 'Te mostramos cómo sacarle provecho a Power Stack. Toma menos de un minuto.',
        tab: MainNavController.home,
      ),
    _Step(
      icon: Icons.space_dashboard_rounded,
      title: 'Todo en cinco secciones',
      body: 'Inicio resume tu día: entrenamiento, comidas, agua y peso. Desde esta barra llegas a lo demás.',
      tab: MainNavController.home,
      target: TourTargets.navBar,
    ),
    _Step(
      icon: Icons.fitness_center_rounded,
      title: 'Arma tu rutina',
      body: 'Toca + para crear la tuya o elige un programa listo. Al entrenar, la app te sugiere '
          'cuánto peso usar en cada serie.',
      tab: MainNavController.train,
      target: TourTargets.newRoutine,
    ),
    _Step(
      icon: Icons.photo_camera_rounded,
      title: 'Registra tu comida con una foto',
      body: 'La IA calcula las calorías y te dice si vas bien. En «Mi dieta» te arma un menú de 7 días con sus recetas.',
      tab: MainNavController.nutrition,
      target: TourTargets.addMeal,
    ),
    _Step(
      icon: Icons.insights_rounded,
      title: 'Mira cuánto avanzas',
      body: 'Sube hoy tu peso y 3 fotos: serán tu punto de partida. A los 7 días las repites y '
          'recibes tu calificación, y así cada semana.',
      tab: MainNavController.progress,
      target: TourTargets.photosTab,
      innerTab: 3,
    ),
    _Step(
      icon: Icons.person_rounded,
      title: 'Completa tus datos',
      body: 'Con tu edad, estatura, peso y meta calculamos tus calorías. En «Notificaciones» '
          'eliges qué te recordamos y a qué hora.',
      tab: MainNavController.profile,
      target: TourTargets.profile,
    ),
  ];

  int _index = 0;
  Rect? _hole;
  bool _moving = false;

  int get _numbered => _steps.length - (widget.welcome ? 1 : 0);
  bool get _isWelcome => widget.welcome && _index == 0;
  bool get _isLast => _index == _steps.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Al abrir y al girar la pantalla se vuelve a ubicar lo señalado.
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _go(_index));
  }

  Future<void> _go(int index) async {
    if (_moving || !mounted) return;
    _moving = true;
    final step = _steps[index];
    Get.find<MainNavController>().currentIndex.value = step.tab;
    final target = step.target?.currentContext;
    if (step.innerTab != null && target != null) {
      DefaultTabController.maybeOf(target)?.animateTo(step.innerTab!);
    }
    // La sección nueva se dibuja en este cuadro; recién después se puede medir.
    await WidgetsBinding.instance.endOfFrame;
    _moving = false;
    if (!mounted) return;
    setState(() {
      _index = index;
      _hole = _locate(step.target);
    });
  }

  Rect? _locate(GlobalKey? target) {
    final box = target?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final screen = (Offset.zero & MediaQuery.sizeOf(context)).deflate(4);
    final rect = (box.localToGlobal(Offset.zero) & box.size).inflate(8);
    return rect.overlaps(screen) ? rect.intersect(screen) : null;
  }

  void _next() => _isLast ? Navigator.pop(context) : _go(_index + 1);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
    final hole = _hole ?? Rect.fromCenter(center: size.center(Offset.zero), width: 0, height: 0);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              // Tocar lo que se señala también avanza.
              onTapUp: (tap) {
                if (_hole?.contains(tap.globalPosition) ?? false) _next();
              },
              child: TweenAnimationBuilder<Rect?>(
                tween: RectTween(end: hole),
                duration: motion,
                curve: Curves.easeInOutCubic,
                builder: (_, rect, __) => CustomPaint(painter: _Spotlight(rect ?? hole)),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: motion,
              child: _CardLayer(
                key: ValueKey(_index),
                hole: _hole,
                child: _card(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    final step = _steps[_index];
    final number = _index + (widget.welcome ? 0 : 1);
    final askProfile = _isLast && Get.find<NutritionController>().missingProfile.isNotEmpty;

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: AppCard(
        radius: AppRadii.xl,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                  child: Icon(step.icon, color: AppColors.brandText(context)),
                ),
                if (!_isWelcome) ...[
                  const SizedBox(width: 16),
                  Expanded(child: _Progress(step: number, total: _numbered)),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              namesRoute: true,
              header: true,
              child: Text(step.title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 6),
            Text(step.body, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
            const SizedBox(height: 14),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                if (_isLast && !askProfile)
                  const SizedBox.shrink()
                else
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(_isWelcome || askProfile ? 'Ahora no' : 'Saltar'),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_isWelcome && number > 1)
                      IconButton(
                        tooltip: 'Paso anterior',
                        onPressed: () => _go(_index - 1),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                        ),
                        onPressed: askProfile ? () => Navigator.pop(context, true) : _next,
                        child: Text(
                          _isWelcome
                              ? 'Ver recorrido'
                              : askProfile
                                  ? 'Completar ahora'
                                  : _isLast
                                      ? 'Listo'
                                      : 'Siguiente',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Ubica la tarjeta en el lado con más espacio, sin tapar lo señalado.
class _CardLayer extends StatelessWidget {
  final Rect? hole;
  final Widget child;
  const _CardLayer({super.key, required this.hole, required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final h = hole;
    final below = h != null && size.height - safe.bottom - h.bottom > h.top - safe.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        below ? h.bottom + 14 : safe.top + 14,
        20,
        h == null || below ? safe.bottom + 14 : size.height - h.top + 14,
      ),
      child: Align(
        alignment: h == null
            ? Alignment.center
            : below
                ? Alignment.topCenter
                : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final int step;
  final int total;
  const _Progress({required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Paso $step de $total',
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 1; i <= total; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: i <= step
                      ? AppColors.primary
                      : scheme.onSurface.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Oscurece la pantalla y deja a la vista solo lo señalado.
class _Spotlight extends CustomPainter {
  final Rect hole;
  const _Spotlight(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
        hole, Radius.circular(math.min(20, hole.shortestSide / 2)));
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(shape),
      Paint()..color = const Color(0xC2000000),
    );
    if (hole.shortestSide < 1) return;
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(_Spotlight old) => old.hole != hole;
}
