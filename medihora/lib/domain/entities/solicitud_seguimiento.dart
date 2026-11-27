enum TipoSolicitud { incidencia, revision }

extension TipoSolicitudX on TipoSolicitud {
  String get etiqueta => this == TipoSolicitud.incidencia ? 'Incidencia' : 'Solicitud de revisión';
}

/// Incidencia o solicitud de revisión que el paciente envía a su red de cuidado.
/// No es un diagnóstico: solo avisa a las personas autorizadas.
class SolicitudSeguimiento {
  const SolicitudSeguimiento({
    required this.id,
    required this.pacienteId,
    required this.tipo,
    required this.mensaje,
    required this.fecha,
    this.atendida = false,
  });

  final String id;
  final String pacienteId;
  final TipoSolicitud tipo;
  final String mensaje;
  final DateTime fecha;
  final bool atendida;
}
