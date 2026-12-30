import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/widgets/app_nav_bar.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/screens/nutrition_screen.dart';
import 'package:fit_tracker_app/features/tour/app_tour.dart';
import 'package:fit_tracker_app/features/workout/presentation/screens/routines_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';

class MainNavController extends GetxController {
  static const home = 0;
  static const train = 1;
  static const nutrition = 2;
  static const progress = 3;
  static const profile = 4;

  final currentIndex = 0.obs;
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Al iniciar sesión se empieza en Inicio, no en la pestaña que quedó abierta al salir.
  final nav = Get.put(MainNavController())..currentIndex.value = MainNavController.home;

  @override
  Widget build(BuildContext context) {
    const screens = [
      DashboardScreen(),
      RoutinesScreen(),
      NutritionScreen(),
      ProgressScreen(),
      ProfileScreen(),
    ];

    return Obx(() => Scaffold(
          body: IndexedStack(
            index: nav.currentIndex.value,
            children: screens,
          ),
          bottomNavigationBar: AppNavBar(
            key: TourTargets.navBar,
            currentIndex: nav.currentIndex.value,
            onTap: (i) => nav.currentIndex.value = i,
          ),
        ));
  }
}
