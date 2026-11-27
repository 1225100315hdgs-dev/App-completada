/// Registro de actividad (solo se agrega; nunca se edita ni se borra).
class EventoBitacora {
  const EventoBitacora({
    required this.id,
    required this.fecha,
    required this.accion,
    required this.entidad,
    this.usuarioId,
    this.entidadId,
    this.detalle,
  });

  final String id;
  final DateTime fecha;

  /// Quién hizo la acción (null si fue el sistema).
  final String? usuarioId;

  /// Ej. "crear", "editar", "confirmar_toma", "iniciar_sesion".
  final String accion;

  /// Tipo del objeto afectado: "medicamento", "toma", "usuario"...
  final String entidad;
  final String? entidadId;
  final String? detalle;
}
