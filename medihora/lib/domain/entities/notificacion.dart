/// Tipos de notificación dentro de la app.
enum TipoNotificacion {
  recordatorio,
  dosisPendiente,
  confirmacion,
  logro,
  avance,
  alertaCuidador,
  observacion,
  sistema,

  /// Tratamiento por terminar, por revisar o actualizado.
  tratamiento,

  /// Incidencia o solicitud de revisión reportada por el paciente.
  incidencia,

  /// Reporte de seguimiento disponible (profesionales).
  reporte,

  /// Recordatorio de cita médica.
  cita,

  /// Un medicamento está por acabarse.
  existencias,

  /// El profesional propone un cambio de tratamiento.
  propuesta,

  /// Aviso general del administrador.
  anuncio,
}

/// Agrupa los tipos para filtrar y para las preferencias de cada persona.
enum CategoriaNotificacion { medicamentos, recompensas, seguimiento, sistema }

extension CategoriaNotificacionX on CategoriaNotificacion {
  String get etiqueta {
    switch (this) {
      case CategoriaNotificacion.medicamentos:
        return 'Medicamentos';
      case CategoriaNotificacion.recompensas:
        return 'Recompensas';
      case CategoriaNotificacion.seguimiento:
        return 'Seguimiento';
      case CategoriaNotificacion.sistema:
        return 'Sistema';
    }
  }
}

enum PrioridadNotificacion { baja, normal, alta }

/// Ciclo de vida de una notificación (igual que la columna `status` en Supabase).
enum EstadoNotificacion { pendiente, programada, enviada, entregada, leida, fallida }

extension EstadoNotificacionX on EstadoNotificacion {
  String get etiqueta {
    switch (this) {
      case EstadoNotificacion.pendiente:
        return 'Pendiente';
      case EstadoNotificacion.programada:
        return 'Programada';
      case EstadoNotificacion.enviada:
        return 'Enviada';
      case EstadoNotificacion.entregada:
        return 'Entregada';
      case EstadoNotificacion.leida:
        return 'Leída';
      case EstadoNotificacion.fallida:
        return 'Fallida';
    }
  }
}

extension TipoNotificacionX on TipoNotificacion {
  String get etiqueta {
    switch (this) {
      case TipoNotificacion.recordatorio:
        return 'Recordatorio';
      case TipoNotificacion.dosisPendiente:
        return 'Dosis pendiente';
      case TipoNotificacion.confirmacion:
        return 'Confirmación';
      case TipoNotificacion.logro:
        return 'Logro';
      case TipoNotificacion.avance:
        return 'Avance';
      case TipoNotificacion.alertaCuidador:
        return 'Alerta';
      case TipoNotificacion.observacion:
        return 'Observación';
      case TipoNotificacion.sistema:
        return 'Sistema';
      case TipoNotificacion.tratamiento:
        return 'Tratamiento';
      case TipoNotificacion.incidencia:
        return 'Incidencia';
      case TipoNotificacion.reporte:
        return 'Reporte';
      case TipoNotificacion.cita:
        return 'Cita';
      case TipoNotificacion.existencias:
        return 'Por acabarse';
      case TipoNotificacion.propuesta:
        return 'Propuesta';
      case TipoNotificacion.anuncio:
        return 'Anuncio';
    }
  }

  CategoriaNotificacion get categoria {
    switch (this) {
      case TipoNotificacion.recordatorio:
      case TipoNotificacion.dosisPendiente:
      case TipoNotificacion.confirmacion:
      case TipoNotificacion.tratamiento:
      case TipoNotificacion.existencias:
      case TipoNotificacion.propuesta:
        return CategoriaNotificacion.medicamentos;
      case TipoNotificacion.logro:
      case TipoNotificacion.avance:
        return CategoriaNotificacion.recompensas;
      case TipoNotificacion.alertaCuidador:
      case TipoNotificacion.observacion:
      case TipoNotificacion.incidencia:
      case TipoNotificacion.reporte:
      case TipoNotificacion.cita:
        return CategoriaNotificacion.seguimiento;
      case TipoNotificacion.sistema:
      case TipoNotificacion.anuncio:
        return CategoriaNotificacion.sistema;
    }
  }

  PrioridadNotificacion get prioridad {
    switch (this) {
      case TipoNotificacion.dosisPendiente:
      case TipoNotificacion.alertaCuidador:
      case TipoNotificacion.incidencia:
        return PrioridadNotificacion.alta;
      case TipoNotificacion.logro:
      case TipoNotificacion.avance:
      case TipoNotificacion.sistema:
        return PrioridadNotificacion.baja;
      default:
        return PrioridadNotificacion.normal;
    }
  }

  /// Texto genérico para la pantalla bloqueada (sin información médica).
  String get textoDiscreto {
    switch (categoria) {
      case CategoriaNotificacion.medicamentos:
        return 'Tienes un aviso sobre tu tratamiento.';
      case CategoriaNotificacion.recompensas:
        return '¡Tienes un nuevo logro en MediHora!';
      case CategoriaNotificacion.seguimiento:
        return 'Tienes un aviso de seguimiento.';
      case CategoriaNotificacion.sistema:
        return 'Tienes un nuevo aviso.';
    }
  }
}

/// Aviso guardado para una persona (destinatario).
/// [clave] evita duplicados: la misma clave para el mismo destinatario no se
/// vuelve a crear (en Supabase es un índice único `recipient_id + dedup_key`).
class Notificacion {
  const Notificacion({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    required this.fecha,
    required this.clave,
    this.leida = false,
    this.referenciaId,
    EstadoNotificacion? estado,
  }) : estado = estado ?? (leida ? EstadoNotificacion.leida : EstadoNotificacion.pendiente);

  final String id;
  final String usuarioId;
  final TipoNotificacion tipo;
  final String titulo;
  final String mensaje;
  final DateTime fecha;
  final String clave;
  final bool leida;

  /// Toma, alerta, logro u observación relacionada (opcional).
  final String? referenciaId;

  final EstadoNotificacion estado;

  CategoriaNotificacion get categoria => tipo.categoria;
  PrioridadNotificacion get prioridad => tipo.prioridad;

  Notificacion marcarLeida() => Notificacion(
        id: id,
        usuarioId: usuarioId,
        tipo: tipo,
        titulo: titulo,
        mensaje: mensaje,
        fecha: fecha,
        clave: clave,
        leida: true,
        referenciaId: referenciaId,
        estado: EstadoNotificacion.leida,
      );
}
