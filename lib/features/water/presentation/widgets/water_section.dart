import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/water/presentation/controllers/water_controller.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_motion.dart';
import 'package:fit_tracker_app/features/water/presentation/widgets/water_tank.dart';

class WaterSection extends StatefulWidget {
  const WaterSection({super.key});

  @override
  State<WaterSection> createState() => _WaterSectionState();
}

class _WaterSectionState extends State<WaterSection> with SingleTickerProviderStateMixin {
  final c = Get.find<WaterController>();
  final _water = WaterMotion();
  late final Ticker _ticker;
  late final Worker _levels;
  double _tickingSince = 0;
  bool? _still;
  ScrollPosition? _scroll;
  double _offset = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _levels = everAll([c.glasses, c.goalGlasses], (_) => _move(() => _water.fillTo(c.progress)));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appears = _still == null;
    _still = MediaQuery.disableAnimationsOf(context) ||
        View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;
    if (appears) {
      _move(() => _water
        ..fillTo(c.progress)
        ..stir(0.7));
    }

    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_onScroll);
    _scroll = scroll?..addListener(_onScroll);
    _offset = scroll != null && scroll.hasPixels ? scroll.pixels : 0;
  }

  @override
  void dispose() {
    _scroll?.removeListener(_onScroll);
    _levels.dispose();
    _ticker.dispose();
    _water.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    _water.advance(_tickingSince + elapsed.inMicroseconds / Duration.microsecondsPerSecond);
    if (!_water.isCalm) return;
    _ticker.stop();
    _tickingSince = _water.now;
  }

  void _move(VoidCallback change) {
    change();
    if (_still ?? false) {
      _water.settle();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  /// El agua se mece cuando la tarjeta se desplaza.
  void _onScroll() {
    final moved = (_scroll!.pixels - _offset).abs();
    _offset = _scroll!.pixels;
    if (moved > 1 && !_still!) _move(() => _water.stir(min(0.7, moved / 30)));
  }

  Future<void> _add() async {
    final completes = c.glasses.value + 1 == c.goalGlasses.value;
    completes ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    _move(() => _water.pour(c.progressAt(c.glasses.value + 1), celebrate: completes));
    if (!await c.addGlass()) _warn();
  }

  Future<void> _remove() async {
    HapticFeedback.selectionClick();
    if (!await c.removeGlass()) _warn();
  }

  void _warn() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
          content: Text('No se pudo guardar. Revisa tu internet e inténtalo de nuevo.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm));
    return Obx(() {
      final glasses = c.glasses.value;
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Agua de hoy', style: theme.textTheme.titleMedium)),
                Text(
                  waterVolume(glasses * WaterController.mlPerGlass),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            Text(
              c.statusText,
              style: theme.textTheme.bodySmall,
              // El emoji de la meta es más alto que las letras y movería la tarjeta.
              strutStyle:
                  StrutStyle.fromTextStyle(theme.textTheme.bodySmall!, forceStrutHeight: true),
            ),
            const SizedBox(height: 12),
            WaterTank(
              water: _water,
              glasses: glasses,
              goal: c.goalGlasses.value,
              still: _still!,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Agregar vaso'),
                    style: FilledButton.styleFrom(
                      backgroundColor: WaterTank.surface,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: shape,
                      textStyle: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: glasses == 0 ? null : _remove,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                    minimumSize: const Size(56, 48),
                    padding: EdgeInsets.zero,
                    shape: shape,
                  ),
                  child: const Icon(Icons.remove_rounded, size: 20, semanticLabel: 'Quitar un vaso'),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// «750 ml», «1,25 L», «2 L».
String waterVolume(int ml) =>
    ml < 1000 ? '$ml\u00A0ml' : '${NumberFormat('0.##', 'es_ES').format(ml / 1000)}\u00A0L';
