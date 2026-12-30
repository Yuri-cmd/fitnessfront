import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';

class StreakBottomActions extends StatelessWidget {
  final GlobalKey shareKey;
  final VoidCallback onShare;
  final String userName;

  const StreakBottomActions({
    super.key,
    required this.shareKey,
    required this.onShare,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Compartir',
            child: GestureDetector(
              onTap: onShare,
              child: Container(
                key: shareKey,
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: onSurface.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border:
                      Border.all(color: onSurface.withValues(alpha: 0.1)),
                ),
                child: Icon(Icons.ios_share,
                    color: onSurface.withValues(alpha: 0.6), size: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: Get.back,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md)),
                  elevation: 0,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '¡Vamos, ${userName.split(' ').first}!',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
