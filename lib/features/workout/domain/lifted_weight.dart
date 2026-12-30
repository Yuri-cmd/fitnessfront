/// Kilos movidos en una sesión: peso × repeticiones de cada serie hecha.
double liftedKg(List<Map<String, dynamic>> sets) =>
    sets.fold(0, (total, s) => total + (s['weight_kg'] as num) * (s['reps_done'] as num));

/// Pesos típicos, para hacerse una idea de cuánto es.
const _things = [
  (100, 'un panda', '🐼'),
  (200, 'un león', '🦁'),
  (500, 'un caballo', '🐴'),
  (1200, 'un auto', '🚗'),
  (2300, 'un rinoceronte', '🦏'),
  (6000, 'un elefante', '🐘'),
  (12000, 'un autobús', '🚌'),
  (30000, 'una ballena jorobada', '🐋'),
];

/// Lo más pesado que se queda corto frente a [kg]. Null si todavía es poco.
({String name, String emoji})? lighterThan(double kg) {
  final beaten = _things.where((thing) => thing.$1 <= kg);
  return beaten.isEmpty ? null : (name: beaten.last.$2, emoji: beaten.last.$3);
}
