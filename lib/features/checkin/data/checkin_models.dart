/// Las tres vistas del control, en el orden en que se piden.
enum PhotoView {
  front('Frente', 'De pie, brazos relajados'),
  side('Lado', 'De perfil, mirando al frente'),
  back('Espalda', 'De espaldas a la cámara');

  final String label;
  final String hint;
  const PhotoView(this.label, this.hint);
}

class CheckinObservation {
  final String area;
  final String detail;

  /// better, same o focus.
  final String trend;

  CheckinObservation.fromJson(Map<String, dynamic> json)
      : area = json['area']?.toString() ?? '',
        detail = json['detail']?.toString() ?? '',
        trend = json['trend']?.toString() ?? 'same';
}

class CheckinAnalysis {
  /// Nota del avance (1–10); null en el primer control, que es la base.
  final int? score;
  final String summary;
  final List<CheckinObservation> observations;
  final List<String> nextSteps;
  final double? weightChange;
  final int? daysSincePrevious;

  CheckinAnalysis.fromJson(Map<String, dynamic> json)
      : score = (json['score'] as num?)?.toInt(),
        summary = json['summary']?.toString() ?? '',
        observations = (json['observations'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(CheckinObservation.fromJson)
            .toList(),
        nextSteps = (json['next_steps'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        weightChange = (json['weight_change'] as num?)?.toDouble(),
        daysSincePrevious = (json['days_since_previous'] as num?)?.toInt();
}

class Checkin {
  final int id;
  final double weight;
  final DateTime createdAt;

  /// null si la IA no estaba disponible: se puede reintentar.
  final CheckinAnalysis? analysis;

  Checkin.fromJson(Map<String, dynamic> json)
      : id = json['id'] as int,
        weight = double.parse(json['weight'].toString()),
        createdAt = DateTime.parse(json['created_at'].toString()).toLocal(),
        analysis = json['analysis'] is Map<String, dynamic>
            ? CheckinAnalysis.fromJson(json['analysis'] as Map<String, dynamic>)
            : null;
}

class CheckinStatus {
  /// Del más reciente al más antiguo.
  final List<Checkin> checkins;
  final bool canCheckIn;
  final DateTime? nextDueAt;

  /// birth_date o minor si la persona no puede usar el control con fotos.
  final String? blockedCode;
  final String? blockedMessage;

  CheckinStatus.fromJson(Map<String, dynamic> json)
      : checkins = (json['checkins'] as List<dynamic>? ?? [])
            .map((e) => Checkin.fromJson(e as Map<String, dynamic>))
            .toList(),
        canCheckIn = json['can_check_in'] == true,
        nextDueAt = DateTime.tryParse(json['next_due_at']?.toString() ?? '')?.toLocal(),
        blockedCode = (json['blocked'] as Map<String, dynamic>?)?['code'] as String?,
        blockedMessage = (json['blocked'] as Map<String, dynamic>?)?['message'] as String?;
}
