import '../domain/entities/alerta_cuidador.dart';
import '../domain/entities/anuncio.dart';
import '../domain/entities/cita_medica.dart';
import '../domain/entities/nota_cuidado.dart';
import '../domain/entities/propuesta_cambio.dart';
import '../domain/entities/registro_salud.dart';
import '../domain/entities/verificacion_profesional.dart';
import '../domain/entities/consumo_agua.dart';
import '../domain/entities/cuidador.dart';
import '../domain/entities/evento_bitacora.dart';
import '../domain/entities/gamificacion.dart';
import '../domain/entities/medicamento.dart';
import '../domain/entities/medicamento_catalogo.dart';
import '../domain/entities/notificacion.dart';
import '../domain/entities/observacion.dart';
import '../domain/entities/recordatorio.dart';
import '../domain/entities/registro_comida.dart';
import '../domain/entities/toma.dart';
import '../domain/entities/solicitud_seguimiento.dart';
import '../domain/entities/usuario.dart';
import '../domain/entities/vinculo_profesional.dart';
import '../domain/value_objects/configuracion_sistema.dart';
import '../domain/value_objects/contacto.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/preferencias_notificacion.dart';
import '../domain/value_objects/dosis.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/horario.dart';
import '../domain/value_objects/parentesco.dart';
import '../domain/value_objects/rol.dart';

/// Conversión entre entidades del dominio y mapas JSON para guardarlas.

DateTime _fecha(Object? v) => DateTime.parse(v as String);

DateTime? _fechaOpcional(Object? v) =>
    v == null ? null : DateTime.parse(v as String);

T _enumDe<T extends Enum>(List<T> valores, Object? nombre) =>
    valores.byName(nombre as String);

/// Convierte usuario a un mapa para guardarlo.
Map<String, dynamic> usuarioAMapa(Usuario u) => {
      'id': u.id,
      'nombre': u.nombre,
      'edad': u.edad,
      'correo': u.correo.valor,
      'contrasenaHash': u.contrasenaHash,
      'rol': u.rol.name,
      'activo': u.activo,
      'consentimientoEn': u.consentimientoEn?.toIso8601String(),
      'fechaNacimiento': u.fechaNacimiento?.toIso8601String(),
      'zonaHoraria': u.zonaHoraria,
      'telefono': u.telefono,
    };

/// Crea usuario a partir de un mapa guardado.
Usuario usuarioDeMapa(Map<String, dynamic> m) => Usuario(
      id: m['id'] as String,
      nombre: m['nombre'] as String,
      edad: m['edad'] as int,
      correo: Correo(m['correo'] as String),
      contrasenaHash: m['contrasenaHash'] as String,
      rol: _enumDe(RolUsuario.values, m['rol']),
      activo: m['activo'] as bool? ?? true,
      consentimientoEn: _fechaOpcional(m['consentimientoEn']),
      fechaNacimiento: _fechaOpcional(m['fechaNacimiento']),
      zonaHoraria: m['zonaHoraria'] as String?,
      telefono: m['telefono'] as String?,
    );

/// Convierte cuidador a un mapa para guardarlo.
Map<String, dynamic> cuidadorAMapa(Cuidador c) => {
      'id': c.id,
      'usuarioId': c.usuarioId,
      'nombre': c.nombre,
      'parentesco': c.parentesco.valor,
      'contactoTipo': c.contacto.tipo.name,
      'contactoValor': c.contacto.valor,
      'consentimiento': c.consentimiento,
      'verificado': c.verificado,
      'permisos': [for (final p in c.permisos) p.clave],
    };

/// Crea cuidador a partir de un mapa guardado.
Cuidador cuidadorDeMapa(Map<String, dynamic> m) => Cuidador(
      id: m['id'] as String,
      usuarioId: m['usuarioId'] as String,
      nombre: m['nombre'] as String,
      parentesco: Parentesco.tryParse(m['parentesco'] as String)!,
      contacto: Contacto(
        tipo: _enumDe(TipoContacto.values, m['contactoTipo']),
        valor: m['contactoValor'] as String,
      ),
      consentimiento: m['consentimiento'] as bool? ?? true,
      verificado: m['verificado'] as bool? ?? true,
      permisos: m['permisos'] is List
          ? {
              for (final p in m['permisos'] as List<dynamic>)
                if (PermisoCuidadorX.deClave(p as String) != null) PermisoCuidadorX.deClave(p)!,
            }
          : permisosCuidadorPorDefecto,
    );

/// Convierte medicamento a un mapa para guardarlo.
Map<String, dynamic> medicamentoAMapa(Medicamento m) => {
      'id': m.id,
      'usuarioId': m.usuarioId,
      'nombre': m.nombre,
      'dosisCantidad': m.dosis.cantidad,
      'dosisUnidad': m.dosis.unidad,
      'horarioHora': m.horario.hora,
      'horarioMinuto': m.horario.minuto,
      'horarioIntervaloHoras': m.horario.intervaloHoras,
      'horarioFrecuencia': m.horario.frecuencia.name,
      'fechaInicio': m.fechaInicio.toIso8601String(),
      'duracionDias': m.duracionDias,
      'indicacionAlimento': m.indicacionAlimento?.name,
      'informacionAdicional': m.informacionAdicional,
      'fechaAlta': m.fechaAlta.toIso8601String(),
      'activo': m.activo,
      'horariosAdicionales': [
        for (final h in m.horariosAdicionales) {'hora': h.hora, 'minuto': h.minuto},
      ],
      'existencias': m.existencias,
      'catalogoId': m.catalogoId,
      'creadoPorId': m.creadoPorId,
    };

/// Lee la dosis guardada. Si los datos son de una versión anterior (un solo
/// texto "1 tableta"), la separa en cantidad y unidad para no perder la medicina.
Dosis _dosisDeMapa(Map<String, dynamic> m) {
  final cantidad = m['dosisCantidad'];
  final unidad = m['dosisUnidad'];
  if (cantidad is num && unidad is String && unidad.isNotEmpty) {
    return Dosis(cantidad: cantidad.toDouble(), unidad: unidad);
  }
  final antigua = m['dosis'];
  return (antigua is String ? Dosis.tryParse(antigua) : null) ??
      const Dosis(cantidad: 1, unidad: 'dosis');
}

/// Crea medicamento a partir de un mapa guardado.
Medicamento medicamentoDeMapa(Map<String, dynamic> m) => Medicamento(
      id: m['id'] as String,
      usuarioId: m['usuarioId'] as String,
      nombre: m['nombre'] as String,
      dosis: _dosisDeMapa(m),
      horario: Horario(
        hora: m['horarioHora'] as int,
        minuto: m['horarioMinuto'] as int? ?? 0,
        intervaloHoras: m['horarioIntervaloHoras'] as int? ?? 24,
        frecuencia: m['horarioFrecuencia'] == null
            ? FrecuenciaHorario.diaria
            : _enumDe(FrecuenciaHorario.values, m['horarioFrecuencia']),
      ),
      fechaInicio: m['fechaInicio'] == null ? null : _fecha(m['fechaInicio']),
      duracionDias: m['duracionDias'] as int?,
      indicacionAlimento: m['indicacionAlimento'] == null
          ? null
          : _enumDe(IndicacionAlimento.values, m['indicacionAlimento']),
      informacionAdicional: m['informacionAdicional'] as String?,
      fechaAlta: _fecha(m['fechaAlta']),
      activo: m['activo'] as bool? ?? true,
      horariosAdicionales: [
        for (final h in (m['horariosAdicionales'] as List<dynamic>? ?? const <dynamic>[]))
          Horario(
            hora: (h as Map)['hora'] as int,
            minuto: h['minuto'] as int? ?? 0,
          ),
      ],
      existencias: (m['existencias'] as num?)?.toDouble(),
      catalogoId: m['catalogoId'] as String?,
      creadoPorId: m['creadoPorId'] as String?,
    );

/// Convierte toma a un mapa para guardarlo.
Map<String, dynamic> tomaAMapa(Toma t) => {
      'id': t.id,
      'medicamentoId': t.medicamentoId,
      'fechaHoraProgramada': t.fechaHoraProgramada.toIso8601String(),
      'estado': t.estado.name,
      'fechaHoraConfirmacion': t.fechaHoraConfirmacion?.toIso8601String(),
      'origenConfirmacion': t.origenConfirmacion?.name,
      'estadoAnterior': t.estadoAnterior?.name,
      'fechaHoraCorreccion': t.fechaHoraCorreccion?.toIso8601String(),
    };

/// Crea toma a partir de un mapa guardado.
Toma tomaDeMapa(Map<String, dynamic> m) => Toma(
      id: m['id'] as String,
      medicamentoId: m['medicamentoId'] as String,
      fechaHoraProgramada: _fecha(m['fechaHoraProgramada']),
      estado: _enumDe(EstadoToma.values, m['estado']),
      fechaHoraConfirmacion: _fechaOpcional(m['fechaHoraConfirmacion']),
      origenConfirmacion: m['origenConfirmacion'] == null
          ? null
          : _enumDe(OrigenConfirmacion.values, m['origenConfirmacion']),
      estadoAnterior: m['estadoAnterior'] == null
          ? null
          : _enumDe(EstadoToma.values, m['estadoAnterior']),
      fechaHoraCorreccion: _fechaOpcional(m['fechaHoraCorreccion']),
    );

/// Convierte recordatorio a un mapa para guardarlo.
Map<String, dynamic> recordatorioAMapa(Recordatorio r) => {
      'id': r.id,
      'tomaId': r.tomaId,
      'fechaHoraProgramada': r.fechaHoraProgramada.toIso8601String(),
      'tipo': r.tipo.name,
      'estado': r.estado.name,
    };

/// Crea recordatorio a partir de un mapa guardado.
Recordatorio recordatorioDeMapa(Map<String, dynamic> m) => Recordatorio(
      id: m['id'] as String,
      tomaId: m['tomaId'] as String,
      fechaHoraProgramada: _fecha(m['fechaHoraProgramada']),
      tipo: _enumDe(TipoRecordatorio.values, m['tipo']),
      estado: _enumDe(EstadoRecordatorio.values, m['estado']),
    );

/// Convierte alerta a un mapa para guardarlo.
Map<String, dynamic> alertaAMapa(AlertaCuidador a) => {
      'id': a.id,
      'tomaId': a.tomaId,
      'cuidadorId': a.cuidadorId,
      'fechaHoraEnvio': a.fechaHoraEnvio.toIso8601String(),
      'estado': a.estado.name,
      'tipo': a.tipo.name,
      'atendidaEn': a.atendidaEn?.toIso8601String(),
      'medio': a.medio?.name,
      'nota': a.nota,
    };

/// Crea alerta a partir de un mapa guardado.
AlertaCuidador alertaDeMapa(Map<String, dynamic> m) => AlertaCuidador(
      id: m['id'] as String,
      tomaId: m['tomaId'] as String,
      cuidadorId: m['cuidadorId'] as String,
      fechaHoraEnvio: _fecha(m['fechaHoraEnvio']),
      estado: _enumDe(EstadoAlerta.values, m['estado']),
      tipo: m['tipo'] == null
          ? TipoAlerta.omitida
          : _enumDe(TipoAlerta.values, m['tipo']),
      atendidaEn: _fechaOpcional(m['atendidaEn']),
      medio:
          m['medio'] == null ? null : _enumDe(MedioContacto.values, m['medio']),
      nota: m['nota'] as String?,
    );

/// Convierte consumo agua a un mapa para guardarlo.
Map<String, dynamic> consumoAguaAMapa(ConsumoAgua c) => {
      'id': c.id,
      'usuarioId': c.usuarioId,
      'fechaHora': c.fechaHora.toIso8601String(),
      'mililitros': c.mililitros,
      'conMedicina': c.conMedicina,
    };

/// Crea consumo agua a partir de un mapa guardado.
ConsumoAgua consumoAguaDeMapa(Map<String, dynamic> m) => ConsumoAgua(
      id: m['id'] as String,
      usuarioId: m['usuarioId'] as String,
      fechaHora: _fecha(m['fechaHora']),
      mililitros: m['mililitros'] as int,
      conMedicina: m['conMedicina'] as bool? ?? false,
    );

/// Convierte comida a un mapa para guardarlo.
Map<String, dynamic> comidaAMapa(RegistroComida c) => {
      'id': c.id,
      'usuarioId': c.usuarioId,
      'fechaHora': c.fechaHora.toIso8601String(),
      'tipo': c.tipo.name,
      'descripcion': c.descripcion,
    };

/// Crea comida a partir de un mapa guardado.
RegistroComida comidaDeMapa(Map<String, dynamic> m) => RegistroComida(
      id: m['id'] as String,
      usuarioId: m['usuarioId'] as String,
      fechaHora: _fecha(m['fechaHora']),
      tipo: _enumDe(TipoComida.values, m['tipo']),
      descripcion: m['descripcion'] as String,
    );

// ---------------- Entidades nuevas ----------------

/// Convierte vínculo profesional a un mapa para guardarlo.
Map<String, dynamic> vinculoProfesionalAMapa(VinculoProfesional v) => {
      'id': v.id,
      'pacienteId': v.pacienteId,
      'correo': v.correoProfesional.valor,
      'nombre': v.nombre,
      'especialidad': v.especialidad,
      'creadoEn': v.creadoEn.toIso8601String(),
      'estado': v.estado.name,
      'revocadoEn': v.revocadoEn?.toIso8601String(),
      'permiteObservaciones': v.permiteObservaciones,
    };

/// Crea vínculo profesional a partir de un mapa guardado.
VinculoProfesional vinculoProfesionalDeMapa(Map<String, dynamic> m) => VinculoProfesional(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      correoProfesional: Correo(m['correo'] as String),
      nombre: m['nombre'] as String?,
      especialidad: m['especialidad'] as String?,
      creadoEn: _fecha(m['creadoEn']),
      estado: m['estado'] == null ? EstadoVinculo.activo : _enumDe(EstadoVinculo.values, m['estado']),
      revocadoEn: _fechaOpcional(m['revocadoEn']),
      permiteObservaciones: m['permiteObservaciones'] as bool? ?? true,
    );

/// Convierte observación a un mapa para guardarlo.
Map<String, dynamic> observacionAMapa(Observacion o) => {
      'id': o.id,
      'pacienteId': o.pacienteId,
      'profesionalId': o.profesionalId,
      'medicamentoId': o.medicamentoId,
      'texto': o.texto,
      'fecha': o.fecha.toIso8601String(),
    };

/// Crea observación a partir de un mapa guardado.
Observacion observacionDeMapa(Map<String, dynamic> m) => Observacion(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      profesionalId: m['profesionalId'] as String,
      medicamentoId: m['medicamentoId'] as String?,
      texto: m['texto'] as String,
      fecha: _fecha(m['fecha']),
    );

/// Convierte notificación a un mapa para guardarlo.
Map<String, dynamic> notificacionAMapa(Notificacion n) => {
      'id': n.id,
      'usuarioId': n.usuarioId,
      'tipo': n.tipo.name,
      'titulo': n.titulo,
      'mensaje': n.mensaje,
      'fecha': n.fecha.toIso8601String(),
      'clave': n.clave,
      'leida': n.leida,
      'referenciaId': n.referenciaId,
      'estado': n.estado.name,
    };

/// Crea notificación a partir de un mapa guardado.
Notificacion notificacionDeMapa(Map<String, dynamic> m) => Notificacion(
      id: m['id'] as String,
      usuarioId: m['usuarioId'] as String,
      tipo: _enumDe(TipoNotificacion.values, m['tipo']),
      titulo: m['titulo'] as String,
      mensaje: m['mensaje'] as String,
      fecha: _fecha(m['fecha']),
      clave: m['clave'] as String,
      leida: m['leida'] as bool? ?? false,
      referenciaId: m['referenciaId'] as String?,
      estado: m['estado'] == null ? null : _enumDe(EstadoNotificacion.values, m['estado']),
    );

/// Convierte catálogo a un mapa para guardarlo.
Map<String, dynamic> catalogoAMapa(MedicamentoCatalogo c) => {
      'id': c.id,
      'nombre': c.nombre,
      'presentacion': c.presentacion,
      'descripcion': c.descripcion,
      'activo': c.activo,
    };

/// Crea catálogo a partir de un mapa guardado.
MedicamentoCatalogo catalogoDeMapa(Map<String, dynamic> m) => MedicamentoCatalogo(
      id: m['id'] as String,
      nombre: m['nombre'] as String,
      presentacion: m['presentacion'] as String? ?? '',
      descripcion: m['descripcion'] as String?,
      activo: m['activo'] as bool? ?? true,
    );

/// Convierte logro a un mapa para guardarlo.
Map<String, dynamic> logroAMapa(DefinicionLogro l) => {
      'codigo': l.codigo,
      'titulo': l.titulo,
      'descripcion': l.descripcion,
      'icono': l.icono,
      'criterio': l.criterio.name,
      'meta': l.meta,
      'puntos': l.puntos,
      'activo': l.activo,
    };

/// Crea logro a partir de un mapa guardado.
DefinicionLogro logroDeMapa(Map<String, dynamic> m) => DefinicionLogro(
      codigo: m['codigo'] as String,
      titulo: m['titulo'] as String,
      descripcion: m['descripcion'] as String? ?? '',
      icono: m['icono'] as String? ?? 'star',
      criterio: _enumDe(CriterioLogro.values, m['criterio']),
      meta: (m['meta'] as num).toInt(),
      puntos: (m['puntos'] as num? ?? 0).toInt(),
      activo: m['activo'] as bool? ?? true,
    );

/// Convierte recompensa a un mapa para guardarlo.
Map<String, dynamic> recompensaAMapa(Recompensa r) => {
      'codigo': r.codigo,
      'titulo': r.titulo,
      'descripcion': r.descripcion,
      'icono': r.icono,
      'puntosRequeridos': r.puntosRequeridos,
      'activo': r.activo,
    };

/// Crea recompensa a partir de un mapa guardado.
Recompensa recompensaDeMapa(Map<String, dynamic> m) => Recompensa(
      codigo: m['codigo'] as String,
      titulo: m['titulo'] as String,
      descripcion: m['descripcion'] as String? ?? '',
      icono: m['icono'] as String? ?? 'star',
      puntosRequeridos: (m['puntosRequeridos'] as num).toInt(),
      activo: m['activo'] as bool? ?? true,
    );

/// Convierte configuración a un mapa para guardarlo.
Map<String, dynamic> configuracionAMapa(ConfiguracionSistema c) => {
      'tiposInactivos': [for (final t in c.tiposInactivos) t.name],
      'gamificacionActiva': c.gamificacionActiva,
      'exigirVerificacion': c.exigirVerificacion,
    };

/// Tipos que existían en la versión 2.0 (para leer configuraciones antiguas).
const List<String> _tiposV20 = [
  'recordatorio', 'dosisPendiente', 'confirmacion', 'logro', 'avance', 'alertaCuidador', 'observacion', 'sistema',
];

/// Crea configuración a partir de un mapa guardado.
ConfiguracionSistema configuracionDeMapa(Map<String, dynamic> m) {
  final inactivos = <TipoNotificacion>{};
  if (m['tiposInactivos'] is List) {
    for (final n in m['tiposInactivos'] as List<dynamic>) {
      for (final t in TipoNotificacion.values) {
        if (t.name == n) inactivos.add(t);
      }
    }
  } else {
    // Formato anterior (lista de activos): solo los tipos de la v2.0 que no estaban se apagan.
    final activos = (m['tiposActivos'] as List<dynamic>? ?? _tiposV20).map((e) => '$e').toSet();
    for (final t in TipoNotificacion.values) {
      if (_tiposV20.contains(t.name) && !activos.contains(t.name)) inactivos.add(t);
    }
  }
  return ConfiguracionSistema(
    tiposInactivos: inactivos,
    gamificacionActiva: m['gamificacionActiva'] as bool? ?? true,
    exigirVerificacion: m['exigirVerificacion'] as bool? ?? false,
  );
}

/// Convierte evento a un mapa para guardarlo.
Map<String, dynamic> eventoAMapa(EventoBitacora e) => {
      'id': e.id,
      'fecha': e.fecha.toIso8601String(),
      'usuarioId': e.usuarioId,
      'accion': e.accion,
      'entidad': e.entidad,
      'entidadId': e.entidadId,
      'detalle': e.detalle,
    };

/// Crea evento a partir de un mapa guardado.
EventoBitacora eventoDeMapa(Map<String, dynamic> m) => EventoBitacora(
      id: m['id'] as String,
      fecha: _fecha(m['fecha']),
      usuarioId: m['usuarioId'] as String?,
      accion: m['accion'] as String,
      entidad: m['entidad'] as String,
      entidadId: m['entidadId'] as String?,
      detalle: m['detalle'] as String?,
    );

/// Convierte preferencias a un mapa para guardarlo.
Map<String, dynamic> preferenciasAMapa(PreferenciasNotificacion p) => {
      'activas': p.activas,
      'push': p.push,
      'recordatorios': p.recordatorios,
      'minutosAntes': p.minutosAntes,
      'alHorario': p.alHorario,
      'pendientes': p.pendientes,
      'minutosPendiente': p.minutosPendiente,
      'segundoRecordatorio': p.segundoRecordatorio,
      'minutosSegundo': p.minutosSegundo,
      'finTratamiento': p.finTratamiento,
      'recompensas': p.recompensas,
      'seguimientoFamiliar': p.seguimientoFamiliar,
      'silencio': p.silencio,
      'silencioInicio': p.silencioInicio,
      'silencioFin': p.silencioFin,
      'silenciarMedicamentos': p.silenciarMedicamentos,
      'tiposDesactivados': [for (final t in p.tiposDesactivados) t.name],
      'recordatoriosEnDispositivo': p.recordatoriosEnDispositivo,
      'citas': p.citas,
      'existencias': p.existencias,
      'diasAvisoExistencias': p.diasAvisoExistencias,
      'modoFacil': p.modoFacil,
      'escalaTexto': p.escalaTexto,
      'leerEnVoz': p.leerEnVoz,
    };

/// Crea preferencias a partir de un mapa guardado.
PreferenciasNotificacion preferenciasDeMapa(Map<String, dynamic> m) {
  const d = PreferenciasNotificacion();
  final tipos = <TipoNotificacion>{};
  for (final n in (m['tiposDesactivados'] as List<dynamic>? ?? const <dynamic>[])) {
    for (final t in TipoNotificacion.values) {
      if (t.name == n) tipos.add(t);
    }
  }
  return PreferenciasNotificacion(
    activas: m['activas'] as bool? ?? d.activas,
    push: m['push'] as bool? ?? d.push,
    recordatorios: m['recordatorios'] as bool? ?? d.recordatorios,
    minutosAntes: (m['minutosAntes'] as num?)?.toInt() ?? d.minutosAntes,
    alHorario: m['alHorario'] as bool? ?? d.alHorario,
    pendientes: m['pendientes'] as bool? ?? d.pendientes,
    minutosPendiente: (m['minutosPendiente'] as num?)?.toInt() ?? d.minutosPendiente,
    segundoRecordatorio: m['segundoRecordatorio'] as bool? ?? d.segundoRecordatorio,
    minutosSegundo: (m['minutosSegundo'] as num?)?.toInt() ?? d.minutosSegundo,
    finTratamiento: m['finTratamiento'] as bool? ?? d.finTratamiento,
    recompensas: m['recompensas'] as bool? ?? d.recompensas,
    seguimientoFamiliar: m['seguimientoFamiliar'] as bool? ?? d.seguimientoFamiliar,
    silencio: m['silencio'] as bool? ?? d.silencio,
    silencioInicio: (m['silencioInicio'] as num?)?.toInt() ?? d.silencioInicio,
    silencioFin: (m['silencioFin'] as num?)?.toInt() ?? d.silencioFin,
    silenciarMedicamentos: m['silenciarMedicamentos'] as bool? ?? d.silenciarMedicamentos,
    tiposDesactivados: tipos,
    recordatoriosEnDispositivo: m['recordatoriosEnDispositivo'] as bool? ?? d.recordatoriosEnDispositivo,
    citas: m['citas'] as bool? ?? d.citas,
    existencias: m['existencias'] as bool? ?? d.existencias,
    diasAvisoExistencias: (m['diasAvisoExistencias'] as num?)?.toInt() ?? d.diasAvisoExistencias,
    modoFacil: m['modoFacil'] as bool? ?? d.modoFacil,
    escalaTexto: (m['escalaTexto'] as num?)?.toDouble() ?? d.escalaTexto,
    leerEnVoz: m['leerEnVoz'] as bool? ?? d.leerEnVoz,
  );
}

/// Convierte solicitud a un mapa para guardarlo.
Map<String, dynamic> solicitudAMapa(SolicitudSeguimiento s) => {
      'id': s.id,
      'pacienteId': s.pacienteId,
      'tipo': s.tipo.name,
      'mensaje': s.mensaje,
      'fecha': s.fecha.toIso8601String(),
      'atendida': s.atendida,
    };

/// Crea solicitud a partir de un mapa guardado.
SolicitudSeguimiento solicitudDeMapa(Map<String, dynamic> m) => SolicitudSeguimiento(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      tipo: _enumDe(TipoSolicitud.values, m['tipo']),
      mensaje: m['mensaje'] as String,
      fecha: _fecha(m['fecha']),
      atendida: m['atendida'] as bool? ?? false,
    );

/// Convierte cita a un mapa para guardarlo.
Map<String, dynamic> citaAMapa(CitaMedica c) => {
      'id': c.id,
      'pacienteId': c.pacienteId,
      'fecha': c.fecha.toIso8601String(),
      'motivo': c.motivo,
      'profesional': c.profesional,
      'lugar': c.lugar,
      'notas': c.notas,
      'creadoPorId': c.creadoPorId,
    };

/// Crea cita a partir de un mapa guardado.
CitaMedica citaDeMapa(Map<String, dynamic> m) => CitaMedica(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      fecha: _fecha(m['fecha']),
      motivo: m['motivo'] as String,
      profesional: m['profesional'] as String?,
      lugar: m['lugar'] as String?,
      notas: m['notas'] as String?,
      creadoPorId: m['creadoPorId'] as String?,
    );

/// Convierte registro salud a un mapa para guardarlo.
Map<String, dynamic> registroSaludAMapa(RegistroSalud r) => {
      'id': r.id,
      'pacienteId': r.pacienteId,
      'fecha': r.fecha.toIso8601String(),
      'tipo': r.tipo.clave,
      'valor': r.valor,
      'valor2': r.valor2,
      'descripcion': r.descripcion,
      'intensidad': r.intensidad,
      'medicamentoId': r.medicamentoId,
    };

/// Crea registro salud a partir de un mapa guardado.
RegistroSalud registroSaludDeMapa(Map<String, dynamic> m) => RegistroSalud(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      fecha: _fecha(m['fecha']),
      tipo: TipoRegistroSaludX.deClave(m['tipo'] as String?),
      valor: (m['valor'] as num?)?.toDouble(),
      valor2: (m['valor2'] as num?)?.toDouble(),
      descripcion: m['descripcion'] as String?,
      intensidad: (m['intensidad'] as num?)?.toInt(),
      medicamentoId: m['medicamentoId'] as String?,
    );

/// Convierte nota cuidado a un mapa para guardarlo.
Map<String, dynamic> notaCuidadoAMapa(NotaCuidado n) => {
      'id': n.id,
      'pacienteId': n.pacienteId,
      'autorId': n.autorId,
      'autorNombre': n.autorNombre,
      'texto': n.texto,
      'fecha': n.fecha.toIso8601String(),
    };

/// Crea nota cuidado a partir de un mapa guardado.
NotaCuidado notaCuidadoDeMapa(Map<String, dynamic> m) => NotaCuidado(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      autorId: m['autorId'] as String,
      autorNombre: m['autorNombre'] as String? ?? '',
      texto: m['texto'] as String,
      fecha: _fecha(m['fecha']),
    );

/// Convierte propuesta a un mapa para guardarlo.
Map<String, dynamic> propuestaAMapa(PropuestaCambio p) => {
      'id': p.id,
      'pacienteId': p.pacienteId,
      'profesionalId': p.profesionalId,
      'medicamentoId': p.medicamentoId,
      'tipo': p.tipo.name,
      'motivo': p.motivo,
      'fecha': p.fecha.toIso8601String(),
      'hora': p.hora,
      'minuto': p.minuto,
      'cantidad': p.cantidad,
      'unidad': p.unidad,
      'estado': p.estado.name,
      'respondidaEn': p.respondidaEn?.toIso8601String(),
    };

/// Crea propuesta a partir de un mapa guardado.
PropuestaCambio propuestaDeMapa(Map<String, dynamic> m) => PropuestaCambio(
      id: m['id'] as String,
      pacienteId: m['pacienteId'] as String,
      profesionalId: m['profesionalId'] as String,
      medicamentoId: m['medicamentoId'] as String,
      tipo: _enumDe(TipoPropuesta.values, m['tipo']),
      motivo: m['motivo'] as String,
      fecha: _fecha(m['fecha']),
      hora: (m['hora'] as num?)?.toInt(),
      minuto: (m['minuto'] as num?)?.toInt(),
      cantidad: (m['cantidad'] as num?)?.toDouble(),
      unidad: m['unidad'] as String?,
      estado: _enumDe(EstadoPropuesta.values, m['estado'] ?? 'pendiente'),
      respondidaEn: _fechaOpcional(m['respondidaEn']),
    );

/// Convierte verificación a un mapa para guardarlo.
Map<String, dynamic> verificacionAMapa(VerificacionProfesional v) => {
      'profesionalId': v.profesionalId,
      'cedula': v.cedula,
      'especialidad': v.especialidad,
      'verificadaEn': v.verificadaEn?.toIso8601String(),
      'verificadaPor': v.verificadaPor,
    };

/// Crea verificación a partir de un mapa guardado.
VerificacionProfesional verificacionDeMapa(Map<String, dynamic> m) => VerificacionProfesional(
      profesionalId: m['profesionalId'] as String,
      cedula: m['cedula'] as String?,
      especialidad: m['especialidad'] as String?,
      verificadaEn: _fechaOpcional(m['verificadaEn']),
      verificadaPor: m['verificadaPor'] as String?,
    );

/// Convierte anuncio a un mapa para guardarlo.
Map<String, dynamic> anuncioAMapa(Anuncio a) => {
      'id': a.id,
      'titulo': a.titulo,
      'mensaje': a.mensaje,
      'fecha': a.fecha.toIso8601String(),
      'roles': [for (final r in a.roles) r.name],
      'autorId': a.autorId,
      'destinatarios': a.destinatarios,
    };

/// Crea anuncio a partir de un mapa guardado.
Anuncio anuncioDeMapa(Map<String, dynamic> m) => Anuncio(
      id: m['id'] as String,
      titulo: m['titulo'] as String,
      mensaje: m['mensaje'] as String,
      fecha: _fecha(m['fecha']),
      roles: {
        for (final r in (m['roles'] as List<dynamic>? ?? const <dynamic>[]))
          for (final x in RolUsuario.values)
            if (x.name == r) x,
      },
      autorId: m['autorId'] as String?,
      destinatarios: (m['destinatarios'] as num?)?.toInt() ?? 0,
    );
