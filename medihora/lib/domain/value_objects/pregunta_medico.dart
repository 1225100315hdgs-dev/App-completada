/// Una duda que el paciente quiere hacerle a su médico.
class PreguntaMedico {
  /// Crea [PreguntaMedico] con los datos indicados.
  const PreguntaMedico({
    required this.id,
    required this.texto,
    required this.creada,
    this.respuesta = '',
    this.respondidaEn,
  });

  /// Identificador único.
  final String id;

  /// La pregunta como la escribió el paciente.
  final String texto;

  /// Cuándo se anotó.
  final DateTime creada;

  /// Lo que contestó el médico (opcional).
  final String respuesta;

  /// Cuándo se marcó como respondida (null si sigue pendiente).
  final DateTime? respondidaEn;

  /// Ya se le preguntó al médico.
  bool get respondida => respondidaEn != null;

  /// Devuelve una copia marcada como respondida o pendiente.
  PreguntaMedico conRespuesta(String? respuesta, DateTime? cuando) => PreguntaMedico(
        id: id,
        texto: texto,
        creada: creada,
        respuesta: respuesta ?? '',
        respondidaEn: cuando,
      );

  /// Convierte a mapa para guardarla.
  Map<String, Object?> aMapa() => {
        'id': id,
        'texto': texto,
        'creada': creada.toIso8601String(),
        'respuesta': respuesta,
        'respondidaEn': respondidaEn?.toIso8601String(),
      };

  /// Lee un mapa guardado; devuelve null si está incompleto.
  static PreguntaMedico? deMapa(Map<String, Object?> m) {
    final id = m['id'];
    final texto = m['texto'];
    final creada = DateTime.tryParse('${m['creada']}');
    if (id is! String || texto is! String || texto.trim().isEmpty || creada == null) return null;
    final r = m['respondidaEn'];
    return PreguntaMedico(
      id: id,
      texto: texto,
      creada: creada,
      respuesta: m['respuesta'] is String ? m['respuesta']! as String : '',
      respondidaEn: r is String ? DateTime.tryParse(r) : null,
    );
  }
}
