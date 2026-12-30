import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/features/checkin/data/checkin_models.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_controller.dart';
import 'package:fit_tracker_app/features/checkin/presentation/checkin_result.dart';
import 'package:fit_tracker_app/features/home/presentation/widgets/profile_sheet.dart';

const _consentKey = 'ai_progress_photos_consent';

Future<bool> _ensureConsent(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_consentKey) == true) return true;
  if (!context.mounted) return false;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Tus fotos son privadas'),
      content: const Text(
        'Para revisar tus fotos y comparar tu progreso enviamos a Google Gemini las de este control '
        'y las del anterior, tu peso, tu objetivo y tu número de entrenamientos. No enviamos tu nombre '
        'ni tu correo.\n\n'
        'Se guardan en nuestro servidor, solo tú las ves en la app y puedes borrarlas cuando '
        'quieras. Usa ropa deportiva; no hace falta mostrar la cara.\n\n'
        'La nota es orientativa y no reemplaza a un profesional.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Acepto')),
      ],
    ),
  );
  if (accepted == true) await prefs.setBool(_consentKey, true);
  return accepted == true;
}

/// Abre el control semanal, pidiendo antes la fecha de nacimiento y el permiso.
Future<void> openCheckinForm(BuildContext context) async {
  final c = Get.find<CheckinController>();
  if (c.status.value?.blockedCode == 'birth_date') {
    await showProfileSheet(context);
    await c.load();
    if (c.status.value?.blockedCode != null) return;
  }
  if (!context.mounted || !await _ensureConsent(context)) return;
  final saved = await Get.to<Checkin>(() => const CheckinFormScreen());
  if (saved != null && context.mounted) await showCheckinResult(context, saved, c.status.value);
}

class CheckinFormScreen extends StatefulWidget {
  const CheckinFormScreen({super.key});

  @override
  State<CheckinFormScreen> createState() => _CheckinFormScreenState();
}

class _CheckinFormScreenState extends State<CheckinFormScreen> {
  /// El primero es el punto de partida: se guarda sin calificar.
  final bool _isFirst = Get.find<CheckinController>().status.value?.isFirst ?? false;
  final _weight = TextEditingController();
  final _photos = <PhotoView, XFile>{};
  final _previews = <PhotoView, Uint8List>{};
  bool _readingScale = false;
  bool _sending = false;
  String? _error;

  bool get _busy => _readingScale || _sending;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<XFile?> _pick(String title) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(sheet).textTheme.titleMedium),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;
    try {
      return await ImagePicker().pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
        // Sin ubicación ni otros metadatos de la galería.
        requestFullMetadata: false,
      );
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo abrir. Revisa los permisos en Ajustes.');
      return null;
    }
  }

  Future<void> _takePhoto(PhotoView view) async {
    final photo = await _pick('Foto de ${view.label.toLowerCase()}');
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photos[view] = photo;
      _previews[view] = bytes;
      _error = null;
    });
  }

  Future<void> _scanScale() async {
    final photo = await _pick('Foto de la báscula');
    if (photo == null || !mounted) return;
    setState(() {
      _readingScale = true;
      _error = null;
    });
    final result = await Get.find<CheckinController>().readScale(photo);
    if (!mounted) return;
    setState(() {
      _readingScale = false;
      _error = result.error;
      if (result.weight != null) {
        _weight.text = result.weight!.toStringAsFixed(1).replaceAll('.', ',');
      }
    });
  }

  Future<void> _submit() async {
    final weight = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    if (weight == null || weight < 20 || weight > 300) {
      setState(() => _error = 'Escribe tu peso en kg o toma una foto de la báscula.');
      return;
    }
    final missing = PhotoView.values.where((v) => !_photos.containsKey(v));
    if (missing.isNotEmpty) {
      setState(() => _error =
          'Falta la foto de ${missing.map((v) => v.label.toLowerCase()).join(' y de ')}.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await Get.find<CheckinController>().create(weight, _photos);
    if (!mounted) return;
    if (result.error != null) {
      setState(() {
        _sending = false;
        _error = result.error;
      });
      return;
    }
    Navigator.pop(context, result.checkin);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: Text(_isFirst ? 'Tu punto de partida' : 'Control semanal')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('1. Tu peso', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            TextField(
              controller: _weight,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'Ej: 74,5', suffixText: 'kg'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _scanScale,
              icon: const Icon(Icons.monitor_weight_outlined),
              label: Text(_readingScale ? 'Leyendo la báscula…' : 'Leer con foto de la báscula'),
            ),
            const SizedBox(height: 26),
            Text('2. Tus fotos', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              _isFirst
                  ? 'De cuerpo entero, con ropa deportiva. Elige un lugar con buena luz donde puedas '
                      'repetirlas cada semana.'
                  : 'De cuerpo entero, con ropa deportiva. Usa el mismo lugar, luz y distancia que la '
                      'vez anterior para que la comparación sea justa.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final view in PhotoView.values) ...[
                  if (view != PhotoView.front) const SizedBox(width: 10),
                  Expanded(
                    child: _PhotoSlot(
                      view: view,
                      preview: _previews[view],
                      onTap: _busy ? null : () => _takePhoto(view),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: 10),
            ],
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: Text(switch ((_sending, _isFirst)) {
                (true, true) => 'Revisando tus fotos…',
                (true, false) => 'Calificando tu avance…',
                (false, true) => 'Guardar mi punto de partida',
                (false, false) => 'Guardar y calificar',
              }),
            ),
            if (_sending) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text('Puede tardar hasta un minuto. No cierres la app.',
                  textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  final PhotoView view;
  final Uint8List? preview;
  final VoidCallback? onTap;

  const _PhotoSlot({required this.view, required this.preview, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = preview != null;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Semantics(
            button: true,
            label: 'Foto de ${view.label.toLowerCase()}${done ? ', lista' : ''}',
            child: Material(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: done
                      ? AppColors.primary
                      : theme.colorScheme.onSurface.withValues(alpha: 0.14),
                  width: done ? 2 : 1,
                ),
              ),
              child: InkWell(
                onTap: onTap,
                child: done
                    ? Image.memory(preview!, fit: BoxFit.cover, width: double.infinity)
                    : Icon(Icons.add_a_photo_outlined,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(view.label, style: theme.textTheme.titleSmall),
        Text(done ? 'Toca para cambiar' : view.hint,
            textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
