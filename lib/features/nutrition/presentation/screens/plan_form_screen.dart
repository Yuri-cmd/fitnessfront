import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/nutrition/presentation/controllers/nutrition_controller.dart';

const goalLabels = {
  'lose': 'Bajar grasa',
  'maintain': 'Mantenerme',
  'gain': 'Ganar músculo',
};

class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key});

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  final _c = Get.find<NutritionController>();
  late final _country = TextEditingController(text: _saved('country') ?? 'Perú');
  late final _restrictions = TextEditingController(text: _saved('restrictions'));
  late final _dislikes = TextEditingController(text: _saved('dislikes'));
  late String _goal = _c.plan.value?.goal ?? 'maintain';
  late int _meals =
      int.tryParse(_c.plan.value?.preferences['meals_per_day']?.toString() ?? '') ?? 4;
  String? _error;

  String? _saved(String key) => _c.plan.value?.preferences[key]?.toString();

  @override
  void dispose() {
    _country.dispose();
    _restrictions.dispose();
    _dislikes.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final error = await _c.generatePlan({
      'goal': _goal,
      'meals_per_day': _meals,
      'country': _country.text.trim(),
      'restrictions': _restrictions.text.trim(),
      'dislikes': _dislikes.text.trim(),
    });
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Crear mi dieta')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('¿Cuál es tu objetivo?', style: title),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in goalLabels.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _goal == entry.key,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _goal = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Comidas por día', style: title),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3')),
              ButtonSegment(value: 4, label: Text('4')),
              ButtonSegment(value: 5, label: Text('5')),
            ],
            selected: {_meals},
            onSelectionChanged: (s) => setState(() => _meals = s.first),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _country,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'País (para los alimentos)'),
          ),
          TextField(
            controller: _restrictions,
            maxLength: 300,
            decoration: const InputDecoration(
                labelText: 'Alergias o restricciones', hintText: 'Ej: sin lactosa'),
          ),
          TextField(
            controller: _dislikes,
            maxLength: 300,
            decoration: const InputDecoration(
                labelText: 'Alimentos que no te gustan', hintText: 'Ej: hígado, brócoli'),
          ),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 8),
          ],
          Obx(() => ElevatedButton(
                onPressed: _c.isGenerating.value ? null : _generate,
                child: Text(_c.isGenerating.value
                    ? 'Creando tu menú… puede tardar un minuto'
                    : 'Generar mi dieta'),
              )),
          const SizedBox(height: 12),
          Text(
            'Orientación general: si tienes una condición médica, estás embarazada o has '
            'tenido un trastorno alimentario, consulta antes con un profesional.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
