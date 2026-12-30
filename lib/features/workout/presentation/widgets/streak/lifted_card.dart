import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fit_tracker_app/features/workout/domain/lifted_weight.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/celebration_card.dart';
import 'package:fit_tracker_app/features/workout/presentation/widgets/streak/fire_motion.dart';

/// «7 240 kg», con espacio de miles.
String kilos(double kg) =>
    '${NumberFormat('#,##0', 'en_US').format(kg.round()).replaceAll(',', '\u00A0')}\u00A0kg';

/// Los kilos movidos en la sesión, que suben contando, y algo conocido que pesa menos.
class LiftedCard extends StatelessWidget {
  /// Cuándo termina de contar.
  static const countedAt = 1.3;

  final double kg;

  /// Segundos desde que aparece.
  final double time;

  const LiftedCard({super.key, required this.kg, required this.time});

  @override
  Widget build(BuildContext context) {
    final thing = lighterThan(kg);
    return CelebrationCard(
      time: time,
      child: Row(
        children: [
          if (thing != null) ...[
            Transform.scale(
              scale: phase(time, countedAt, 0.8, Curves.elasticOut),
              child: Text(thing.emoji,
                  textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 40)),
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    kilos(kg * phase(time, 0.2, countedAt - 0.2, Curves.easeOutCubic)),
                    style: const TextStyle(
                      fontSize: 26,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  thing == null ? 'moviste hoy' : 'Hoy moviste más que ${thing.name}',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
