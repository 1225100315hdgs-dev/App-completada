/// Cambio de tratamiento que propone el profesional. Nada se modifica solo:
/// el paciente lo revisa y decide si lo acepta.
enum TipoPropuesta { horario, dosis, suspender }

extension TipoPropuestaX on TipoPropuesta {
  String get etiqueta {
    switch (this) {
      case TipoPropuesta.horario:
        return 'Cambiar horario';
      case TipoPropuesta.dosis:
        return 'Cambiar dosis';
      case TipoPropuesta.suspender:
        return 'Suspender medicamento';
    }
  }
}

enum EstadoPropuesta { pendiente, aceptada, rechazada }

extension EstadoPropuestaX on EstadoPropuesta {
  String get etiqueta {
    switch (this) {
      case EstadoPropuesta.pendiente:
        return 'Pendiente';
      case EstadoPropuesta.aceptada:
        return 'Aceptada';
      case EstadoPropuesta.rechazada:
        return 'Rechazada';
    }
  }
}

class PropuestaCambio {
  const PropuestaCambio({
    required this.id,
    required this.pacienteId,
    required this.profesionalId,
    required this.medicamentoId,
    required this.tipo,
    required this.motivo,
    required this.fecha,
    this.hora,
    this.minuto,
    this.cantidad,
    this.unidad,
    this.estado = EstadoPropuesta.pendiente,
    this.respondidaEn,
  });

  final String id;
  final String pacienteId;
  final String profesionalId;
  final String medicamentoId;
  final TipoPropuesta tipo;
  final String motivo;
  final DateTime fecha;

  /// Nuevo horario (tipo horario).
  final int? hora;
  final int? minuto;

  /// Nueva dosis (tipo dosis).
  final double? cantidad;
  final String? unidad;

  final EstadoPropuesta estado;
  final DateTime? respondidaEn;

  bool get pendiente => estado == EstadoPropuesta.pendiente;

  String get detalle {
    switch (tipo) {
      case TipoPropuesta.horario:
        final h = hora ?? 0;
        final m = minuto ?? 0;
        final h12 = h % 12 == 0 ? 12 : h % 12;
        return 'Nuevo horario: $h12:${m.toString().padLeft(2, '0')} ${h < 12 ? 'a.m.' : 'p.m.'}';
      case TipoPropuesta.dosis:
        final c = cantidad ?? 0;
        return 'Nueva dosis: ${c % 1 == 0 ? c.toInt() : c} ${unidad ?? ''}'.trim();
      case TipoPropuesta.suspender:
        return 'Dejar de tomarlo';
    }
  }

  String? validar() {
    final m = motivo.trim();
    if (m.length < 5) return 'Explica el motivo del cambio (mínimo 5 letras).';
    if (m.length > 500) return 'El motivo es demasiado largo (máximo 500).';
    switch (tipo) {
      case TipoPropuesta.horario:
        if (hora == null || minuto == null || hora! < 0 || hora! > 23 || minuto! < 0 || minuto! > 59) {
          return 'Elige el nuevo horario.';
        }
      case TipoPropuesta.dosis:
        if (cantidad == null || cantidad! <= 0 || cantidad! > 1000) return 'Escribe la nueva cantidad.';
        if ((unidad ?? '').trim().isEmpty) return 'Escribe la unidad (tableta, ml...).';
      case TipoPropuesta.suspender:
        break;
    }
    return null;
  }

  PropuestaCambio responder(bool acepta, DateTime cuando) => PropuestaCambio(
        id: id,
        pacienteId: pacienteId,
        profesionalId: profesionalId,
        medicamentoId: medicamentoId,
        tipo: tipo,
        motivo: motivo,
        fecha: fecha,
        hora: hora,
        minuto: minuto,
        cantidad: cantidad,
        unidad: unidad,
        estado: acepta ? EstadoPropuesta.aceptada : EstadoPropuesta.rechazada,
        respondidaEn: cuando,
      );
}
