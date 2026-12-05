/// Nota que comparten el paciente y sus cuidadores ("Hoy le tocó a Luis…").
class NotaCuidado {
  /// Crea [NotaCuidado] con los datos indicados.
  const NotaCuidado({
    required this.id,
    required this.pacienteId,
    required this.autorId,
    required this.autorNombre,
    required this.texto,
    required this.fecha,
  });

  /// Identificador único de [NotaCuidado].
  final String id;
  /// Identificador de paciente.
  final String pacienteId;
  /// Identificador de quien lo escribió.
  final String autorId;
  /// Autor nombre de [NotaCuidado].
  final String autorNombre;
  /// Texto que se muestra.
  final String texto;
  /// Fecha del registro.
  final DateTime fecha;

  /// Valida texto (operación de [NotaCuidado]).
  static String? validarTexto(String texto) {
    final t = texto.trim();
    if (t.length < 2) return 'Escribe la nota.';
    if (t.length > 500) return 'La nota es demasiado larga (máximo 500).';
    return null;
  }
}
