/// Nota que comparten el paciente y sus cuidadores ("Hoy le tocó a Luis…").
class NotaCuidado {
  const NotaCuidado({
    required this.id,
    required this.pacienteId,
    required this.autorId,
    required this.autorNombre,
    required this.texto,
    required this.fecha,
  });

  final String id;
  final String pacienteId;
  final String autorId;
  final String autorNombre;
  final String texto;
  final DateTime fecha;

  static String? validarTexto(String texto) {
    final t = texto.trim();
    if (t.length < 2) return 'Escribe la nota.';
    if (t.length > 500) return 'La nota es demasiado larga (máximo 500).';
    return null;
  }
}
