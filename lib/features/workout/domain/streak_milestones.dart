const _milestones = [3, 7, 14, 21, 30, 60, 100, 180];
const _year = 365;

/// Días de racha en que la llama cambia de color.
const blueFlameAt = 30;
const violetFlameAt = 100;

/// La meta que sigue a [streak] días de racha. Pasado el año, una por año.
int nextMilestone(int streak) =>
    _milestones.firstWhere((m) => m > streak, orElse: () => (streak ~/ _year + 1) * _year);

bool isMilestone(int streak) => streak > 0 && nextMilestone(streak - 1) == streak;

/// Lo que se dice al terminar de entrenar. [counted] es false si hoy ya había entrenado.
String streakPhrase(int streak, {required bool counted, required bool best}) {
  if (!counted) return '¡Doble entrenamiento hoy!';
  if (streak == 1) return '¡Encendiste tu racha!';
  if (streak == blueFlameAt) return '¡Encendiste la llama azul!';
  if (streak == violetFlameAt) return '¡Encendiste la llama violeta!';
  if (isMilestone(streak)) return '¡Meta de $streak días cumplida!';
  final phrases = [
    '¡Estás en llamas!',
    '¡Imparable!',
    if (best) '¡Es tu mejor racha!',
    '¡Un día más fuerte!',
    '¡Así se construye!',
  ];
  return phrases[streak % phrases.length];
}

/// Cuánto falta para la próxima meta, y qué se gana al llegar.
String milestoneText(int streak) {
  final milestone = nextMilestone(streak);
  final left = milestone - streak;
  final prize = switch (milestone) {
    blueFlameAt => 'encender la llama azul',
    violetFlameAt => 'encender la llama violeta',
    _ => 'tu meta de $milestone',
  };
  return '${left == 1 ? 'Te falta 1 día' : 'Te faltan $left días'} para $prize';
}
