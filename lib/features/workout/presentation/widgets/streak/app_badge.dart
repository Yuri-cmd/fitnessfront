import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';

/// La marca, para que se vea también en la imagen que se comparte.
class AppBadge extends StatelessWidget {
  const AppBadge({super.key});

  @override
  Widget build(BuildContext context) => const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bolt_rounded, size: 18, color: AppColors.primary),
          SizedBox(width: 4),
          Text(
            'POWER STACK',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: 1),
          ),
        ],
      );
}
