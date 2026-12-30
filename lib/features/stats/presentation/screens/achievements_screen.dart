import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/empty_state_view.dart';
import 'package:fit_tracker_app/features/stats/presentation/controllers/stats_controller.dart';
import 'package:fit_tracker_app/features/stats/presentation/widgets/achievement_card.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen>
    with SingleTickerProviderStateMixin {
  final c = Get.find<StatsController>();
  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _load();
  }

  Future<void> _load() async {
    await c.loadAchievements();
    if (mounted) _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final all = c.achievements.value;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Logros'),
          actions: [
            if (all != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '${all.where((a) => a.earnedAt != null).length} de ${all.length}',
                    style: TextStyle(
                        color: AppColors.brandText(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
        body: c.achievementsFailed.value
            ? EmptyStateView(
                icon: Icons.cloud_off_rounded,
                title: 'No pudimos cargar tus logros',
                subtitle: 'Revisa tu conexión.',
                action: TextButton(onPressed: _load, child: const Text('Reintentar')),
              )
            : all == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      for (final (i, a) in all.indexed) ...[
                        // Llegan ordenados: primero los conseguidos.
                        if (i == 0 || (a.earnedAt == null) != (all[i - 1].earnedAt == null))
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : 12, bottom: 10),
                            child: Text(
                              a.earnedAt == null ? 'Por conseguir' : 'Conseguidos',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        _entranceOf(i, all.length, AchievementCard(achievement: a)),
                      ],
                    ],
                  ),
      );
    });
  }

  /// Las tarjetas entran una tras otra.
  Widget _entranceOf(int index, int total, Widget card) {
    final start = (index / total) * 0.6;
    final fade = _entrance.drive(
        CurveTween(curve: Interval(start, start + 0.4, curve: Curves.easeOut)));
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: fade.drive(Tween(begin: const Offset(0, 0.3), end: Offset.zero)),
        child: Padding(padding: const EdgeInsets.only(bottom: 12), child: card),
      ),
    );
  }
}
