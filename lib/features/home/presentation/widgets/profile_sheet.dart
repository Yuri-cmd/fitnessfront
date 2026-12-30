import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/theme/app_radii.dart';
import 'package:fit_tracker_app/core/widgets/section_label.dart';
import 'package:fit_tracker_app/features/metrics/presentation/controllers/fitness_controller.dart';

/// Formulario de datos personales, usado desde Perfil, Inicio y Nutrición.
Future<void> showProfileSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ProfileSheet(),
    );

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet();

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _goalCtrl;
  DateTime? _birthDate;
  String? _gender;
  String? _activityLevel;
  bool _saving = false;

  static const _activities = [
    ('sedentary',           'Sedentario',       'Poco o ningún ejercicio'),
    ('lightly_active',      'Ligeramente activo','Ejercicio ligero 1–3 días/sem'),
    ('moderately_active',   'Moderadamente activo','Ejercicio moderado 3–5 días/sem'),
    ('very_active',         'Muy activo',       'Ejercicio intenso 6–7 días/sem'),
    ('extra_active',        'Extra activo',     'Trabajo físico + entreno diario'),
  ];

  @override
  void initState() {
    super.initState();
    final f = Get.find<FitnessController>();
    _heightCtrl = TextEditingController(text: f.height.value?.toStringAsFixed(0));
    _weightCtrl = TextEditingController(text: f.weight.value?.toStringAsFixed(1));
    _goalCtrl   = TextEditingController(text: f.goalWeight.value?.toStringAsFixed(1));
    _birthDate     = f.birthDate.value;
    _gender        = f.gender.value;
    _activityLevel = f.activityLevel.value;
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 5),
      helpText: 'Fecha de nacimiento',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await Get.find<FitnessController>().updateFullProfile(
      height:        double.tryParse(_heightCtrl.text),
      weight:        double.tryParse(_weightCtrl.text),
      goalWeight:    double.tryParse(_goalCtrl.text),
      birthDate:     _birthDate,
      gender:        _gender,
      activityLevel: _activityLevel,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Perfil actualizado' : 'Error al guardar'),
      backgroundColor: ok ? AppColors.primary : Colors.red.shade400,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scroll) => Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Text('Mi perfil',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900, fontSize: 18)),
                  const Spacer(),
                  if (_saving)
                    const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                  else
                    FilledButton(
                      onPressed: _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
                      ),
                      child: Text('Guardar',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.onPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                children: [
                  const SectionLabel('Medidas corporales', letterSpacing: 0.1),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _numField(_heightCtrl,  'Talla (cm)',  Icons.height_rounded)),
                    const SizedBox(width: 12),
                    Expanded(child: _numField(_weightCtrl,  'Peso actual (kg)', Icons.monitor_weight_outlined)),
                  ]),
                  const SizedBox(height: 12),
                  _numField(_goalCtrl, 'Peso objetivo (kg)', Icons.flag_outlined),
                  const SizedBox(height: 24),

                  const SectionLabel('Fecha de nacimiento', letterSpacing: 0.1),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: scheme.outline.withValues(alpha: 0.4)),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.cake_outlined,
                              size: 20, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 12),
                          Text(
                            _birthDate != null
                                ? '${_birthDate!.day.toString().padLeft(2,'0')}/${_birthDate!.month.toString().padLeft(2,'0')}/${_birthDate!.year}'
                                : 'Seleccionar fecha',
                            style: TextStyle(
                              fontSize: 15,
                              color: _birthDate != null
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  const SectionLabel('Género', letterSpacing: 0.1),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _genderChip('male',   'Masculino', Icons.male_rounded)),
                    const SizedBox(width: 12),
                    Expanded(child: _genderChip('female', 'Femenino',  Icons.female_rounded)),
                  ]),
                  const SizedBox(height: 24),

                  const SectionLabel('Nivel de actividad', letterSpacing: 0.1),
                  const SizedBox(height: 12),
                  ..._activities.map((a) => _activityTile(a.$1, a.$2, a.$3)),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label, IconData icon) =>
      TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
        ),
      );

  Widget _genderChip(String value, String label, IconData icon) {
    final selected = _gender == value;
    final color = AppColors.primary;
    return GestureDetector(
      onTap: () => setState(() => _gender = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(
            color: selected ? color : Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: selected ? color : Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? color : null,
                )),
          ],
        ),
      ),
    );
  }

  Widget _activityTile(String value, String label, String sub) {
    final selected = _activityLevel == value;
    final color = AppColors.primary;
    return GestureDetector(
      onTap: () => setState(() => _activityLevel = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(
            color: selected ? color : Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? color : null,
                      )),
                  Text(sub,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      )),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
