/// Valores posibles de tipo solicitud.
enum TipoSolicitud {
  /// Tipo solicitud: incidencia.
  incidencia,
  /// Tipo solicitud: revisión.
  revision,
}

/// Funciones auxiliares de [TipoSolicitud].
extension TipoSolicitudX on TipoSolicitud {
  /// Texto que se muestra para este valor.
  String get etiqueta => this == TipoSolicitud.incidencia ? 'Incidencia' : 'Solicitud de revisión';
}

/// Incidencia o solicitud de revisión que el paciente envía a su red de cuidado.
/// No es un diagnóstico: solo avisa a las personas autorizadas.
class SolicitudSeguimiento {
  /// Crea [SolicitudSeguimiento] con los datos indicados.
  const SolicitudSeguimiento({
    required this.id,
    required this.pacienteId,
    required this.tipo,
    required this.mensaje,
    required this.fecha,
    this.atendida = false,
  });

  /// Identificador único de [SolicitudSeguimiento].
  final String id;
  /// Identificador de paciente.
  final String pacienteId;
  /// Tipo o categoría.
  final TipoSolicitud tipo;
  /// Mensaje que se muestra al usuario.
  final String mensaje;
  /// Fecha del registro.
  final DateTime fecha;
  /// Indica si ya se atendió.
  final bool atendida;
}
