import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/theme_controller.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fit_tracker_app/features/home/presentation/screens/health_settings_screen.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/account_dialogs.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/profile_sheet.dart';
import 'package:fit_tracker_app/features/notifications/presentation/screens/notification_settings_screen.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/stats/presentation/screens/achievements_screen.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';
import 'package:fit_tracker_app/features/wiki/presentation/screens/wiki_screen.dart';
import 'package:fit_tracker_app/features/workout/presentation/screens/goals_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Get.find<AuthController>();
    final themeController = Get.find<ThemeController>();

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: children),
              ),
            ],
          ),
        );

    Widget tile(IconData icon, String title, VoidCallback onTap, {Color? color}) =>
        ListTile(
          leading: Icon(icon, color: color),
          title: Text(title, style: TextStyle(color: color)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          AppCard(
            key: TourTargets.profile,
            onTap: () async {
              await showProfileSheet(context);
              await Get.find<NutritionController>().load();
            },
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  child: Icon(Icons.person_rounded, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() => Text(auth.userName.value,
                          style: theme.textTheme.titleMedium)),
                      Text('Editar mis datos', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.edit_outlined),
              ],
            ),
          ),
          const SizedBox(height: 20),
          section('Mi entrenamiento', [
            tile(Icons.flag_outlined, 'Metas', () => Get.to(() => const GoalsScreen())),
            tile(Icons.emoji_events_outlined, 'Logros',
                () => Get.to(() => const AchievementsScreen())),
            tile(Icons.menu_book_outlined, 'Guía de ejercicios',
                () => Get.to(() => const WikiScreen())),
          ]),
          section('Ajustes', [
            tile(Icons.notifications_outlined, 'Notificaciones',
                () => Get.to(() => const NotificationSettingsScreen())),
            tile(Icons.favorite_border_rounded, 'Apple Health',
                () => Get.to(() => const HealthSettingsScreen())),
            Obx(() => SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Tema oscuro'),
                  value: themeController.modeObs.value == ThemeMode.system
                      ? theme.brightness == Brightness.dark
                      : themeController.modeObs.value == ThemeMode.dark,
                  onChanged: (_) => themeController.toggle(),
                )),
            tile(Icons.explore_outlined, 'Ver el recorrido', () => showAppTour(context)),
          ]),
          section('Cuenta', [
            tile(Icons.lock_outline, 'Cambiar contraseña',
                () => showChangePasswordDialog(context)),
            tile(Icons.logout_rounded, 'Cerrar sesión', auth.logout),
            tile(Icons.delete_outline, 'Eliminar cuenta',
                () => showDeleteAccountDialog(context), color: AppColors.error),
          ]),
        ],
      ),
    );
  }
}
