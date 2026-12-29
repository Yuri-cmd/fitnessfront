import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';
import 'package:fit_tracker_app/features/nutrition/data/models/nutrition_models.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/widgets/meal_card.dart';

const _consentKey = 'ai_nutrition_consent';
const _mealConsent =
    'Para analizar tus comidas y crear tu dieta, enviamos a Google Gemini las fotos y '
    'textos que escribas, junto con tu objetivo, metas y registros de comida. No '
    'enviamos tu nombre ni tu correo. Las estimaciones son orientativas y no '
    'reemplazan a un nutricionista.';

/// Antes del primer uso se informa que los datos se envían a un tercero.
Future<bool> ensureAiConsent(
  BuildContext context, {
  String key = _consentKey,
  String message = _mealConsent,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(key) == true) return true;
  if (!context.mounted) return false;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Asistente con IA'),
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancelar')),
        TextButton(
            onPressed: () => Navigator.pop(dialog, true), child: const Text('Acepto')),
      ],
    ),
  );
  if (accepted == true) await prefs.setBool(key, true);
  return accepted == true;
}

Future<void> showAddMealSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _AddMealSheet(),
  );
}

class _AddMealSheet extends StatefulWidget {
  const _AddMealSheet();

  @override
  State<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends State<_AddMealSheet> {
  final _description = TextEditingController();
  String _type = _typeForNow();
  XFile? _photo;
  Uint8List? _preview;
  String? _error;
  bool _busy = false;

  static String _typeForNow() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'breakfast';
    if (hour < 16) return 'lunch';
    if (hour < 19) return 'snack';
    return 'dinner';
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = photo;
        _preview = bytes;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo abrir. Revisa los permisos en Ajustes.');
    }
  }

  Future<void> _submit() async {
    final text = _description.text.trim();
    if (_photo == null && text.isEmpty) {
      setState(() => _error = 'Agrega una foto o describe tu comida.');
      return;
    }
    FocusScope.of(context).unfocus();
    if (!await ensureAiConsent(context) || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await Get.find<NutritionController>()
        .addMeal(mealType: _type, description: text, photo: _photo);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _logQuick(QuickMeal meal) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final error = await Get.find<NutritionController>().logQuickMeal(meal, _type);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text('${meal.name} registrada.')));
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Registrar comida', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in mealTypeLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _type == entry.key,
                  showCheckmark: false,
                  onSelected: _busy ? null : (_) => setState(() => _type = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _QuickMeals(onTap: _busy ? null : _logQuick),
          if (_preview != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(_preview!, height: 200, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Cámara'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _description,
            enabled: !_busy,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Describe tu comida (opcional con foto). Ej: 2 huevos y pan integral',
            ),
          ),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 8),
          ],
          ElevatedButton(
            onPressed: _busy ? null : _submit,
            child: _busy && (_photo != null || _description.text.trim().isNotEmpty)
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 10),
                      Text('Analizando…'),
                    ],
                  )
                : const Text('Analizar comida'),
          ),
        ],
      ),
    );
  }
}

/// Favoritas y frecuentes: un toque las registra, sin foto ni IA.
class _QuickMeals extends StatelessWidget {
  final ValueChanged<QuickMeal>? onTap;
  const _QuickMeals({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final meals = Get.find<NutritionController>().quickMeals.toList();
      if (meals.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Registra con un toque', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: meals.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final m = meals[i];
                return SizedBox(
                  width: 156,
                  child: AppCard(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                    onTap: onTap == null ? null : () => onTap!(m),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(m.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(height: 1.2)),
                        ),
                        Row(
                          children: [
                            Icon(m.isFavorite ? Icons.star_rounded : Icons.history_rounded,
                                size: 16,
                                color: m.isFavorite
                                    ? AppColors.gold
                                    : theme.colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                m.isFavorite
                                    ? '${m.calories} kcal'
                                    : '${m.calories} kcal · ${m.times} veces',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Text('O registra una nueva', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
        ],
      );
    });
  }
}
