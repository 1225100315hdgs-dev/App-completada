import '../entities/notificacion.dart';

/// Lo que cada persona decide recibir. Son personales: no afectan a otras cuentas.
/// Corresponde a la tabla `notification_preferences`.
class PreferenciasNotificacion {
  /// Crea [PreferenciasNotificacion] con los datos indicados.
  const PreferenciasNotificacion({
    this.activas = true,
    this.push = true,
    this.recordatorios = true,
    this.minutosAntes = 10,
    this.alHorario = true,
    this.pendientes = true,
    this.minutosPendiente = 15,
    this.segundoRecordatorio = true,
    this.minutosSegundo = 30,
    this.finTratamiento = true,
    this.recompensas = true,
    this.seguimientoFamiliar = true,
    this.silencio = false,
    this.silencioInicio = 22 * 60,
    this.silencioFin = 7 * 60,
    this.silenciarMedicamentos = false,
    this.tiposDesactivados = const <TipoNotificacion>{},
    this.recordatoriosEnDispositivo = false,
    this.citas = true,
    this.existencias = true,
    this.diasAvisoExistencias = 5,
    this.modoFacil = false,
    this.escalaTexto = 1.0,
    this.leerEnVoz = false,
  });

  /// Opciones anticipacion de [PreferenciasNotificacion].
  static const List<int> opcionesAnticipacion = [0, 5, 10, 15, 30, 60];
  /// Opciones pendiente de [PreferenciasNotificacion].
  static const List<int> opcionesPendiente = [10, 15, 20, 30, 45, 60];
  /// Opciones segundo de [PreferenciasNotificacion].
  static const List<int> opcionesSegundo = [20, 30, 45, 60, 90];
  /// Número de opciones días existencias.
  static const List<int> opcionesDiasExistencias = [3, 5, 7, 10];
  /// Opciones escala de [PreferenciasNotificacion].
  static const List<double> opcionesEscala = [1.0, 1.15, 1.3, 1.5];

  /// Interruptor general.
  final bool activas;

  /// Notificaciones al dispositivo (push / locales).
  final bool push;

  /// Recordatorios de medicamentos.
  final bool recordatorios;

  /// Minutos de anticipación del aviso previo (0 = sin aviso previo).
  final int minutosAntes;

  /// Aviso a la hora exacta de la toma.
  final bool alHorario;

  /// Aviso si la dosis sigue sin registrarse.
  final bool pendientes;
  /// Minutos pendiente de [PreferenciasNotificacion].
  final int minutosPendiente;

  /// Segunda notificación si sigue sin registrarse.
  final bool segundoRecordatorio;
  /// Minutos segundo de [PreferenciasNotificacion].
  final int minutosSegundo;

  /// Tratamiento por terminar o por revisar.
  final bool finTratamiento;

  /// Logros, niveles, puntos y retos.
  final bool recompensas;

  /// Avisos de seguimiento (cuidadores y profesionales).
  final bool seguimientoFamiliar;

  /// Horario de silencio (minutos desde la medianoche).
  final bool silencio;
  /// Silencio inicio de [PreferenciasNotificacion].
  final int silencioInicio;
  /// Silencio fin de [PreferenciasNotificacion].
  final int silencioFin;

  /// Si es true, durante el silencio los recordatorios de medicamentos llegan sin sonido
  /// (nunca se omiten para no perder una dosis).
  final bool silenciarMedicamentos;

  /// Tipos desactivados de [PreferenciasNotificacion].
  final Set<TipoNotificacion> tiposDesactivados;

  /// La app programa los recordatorios en este dispositivo (el servidor no los duplica por push).
  final bool recordatoriosEnDispositivo;

  /// Recordatorios de citas médicas.
  final bool citas;

  /// Aviso cuando un medicamento está por acabarse.
  final bool existencias;
  /// Número de días aviso existencias.
  final int diasAvisoExistencias;

  /// Modo fácil: letra y botones grandes, pantalla principal simplificada.
  final bool modoFacil;

  /// Tamaño de letra en modo fácil (1.0 = normal).
  final double escalaTexto;

  /// Leer en voz alta el aviso de la dosis.
  final bool leerEnVoz;

  /// Escala de letra que usa la app.
  double get escalaEfectiva => modoFacil ? escalaTexto : 1.0;

  /// ¿Se debe crear este tipo de notificación para la persona?
  bool permite(TipoNotificacion tipo) {
    if (!activas || tiposDesactivados.contains(tipo)) return false;
    switch (tipo) {
      case TipoNotificacion.recordatorio:
      case TipoNotificacion.dosisPendiente:
        return recordatorios;
      case TipoNotificacion.tratamiento:
        return finTratamiento;
      case TipoNotificacion.logro:
      case TipoNotificacion.avance:
        return recompensas;
      case TipoNotificacion.alertaCuidador:
      case TipoNotificacion.incidencia:
      case TipoNotificacion.reporte:
      case TipoNotificacion.observacion:
        return seguimientoFamiliar;
      case TipoNotificacion.cita:
        return citas;
      case TipoNotificacion.existencias:
        return existencias;
      case TipoNotificacion.propuesta:
        return seguimientoFamiliar;
      case TipoNotificacion.confirmacion:
      case TipoNotificacion.sistema:
      case TipoNotificacion.anuncio:
        return true;
    }
  }

  /// ¿La hora [d] cae dentro del horario de silencio?
  bool enSilencio(DateTime d) {
    if (!silencio || silencioInicio == silencioFin) return false;
    final m = d.hour * 60 + d.minute;
    return silencioInicio < silencioFin
        ? (m >= silencioInicio && m < silencioFin)
        : (m >= silencioInicio || m < silencioFin);
  }

  /// Primer momento después de [d] fuera del silencio.
  DateTime finDelSilencio(DateTime d) {
    if (!enSilencio(d)) return d;
    final fin = DateTime(d.year, d.month, d.day, silencioFin ~/ 60, silencioFin % 60);
    return fin.isAfter(d) ? fin : fin.add(const Duration(days: 1));
  }

  /// Devuelve una copia con los campos indicados cambiados.
  PreferenciasNotificacion copiarCon({
    bool? activas,
    bool? push,
    bool? recordatorios,
    int? minutosAntes,
    bool? alHorario,
    bool? pendientes,
    int? minutosPendiente,
    bool? segundoRecordatorio,
    int? minutosSegundo,
    bool? finTratamiento,
    bool? recompensas,
    bool? seguimientoFamiliar,
    bool? silencio,
    int? silencioInicio,
    int? silencioFin,
    bool? silenciarMedicamentos,
    Set<TipoNotificacion>? tiposDesactivados,
    bool? recordatoriosEnDispositivo,
    bool? citas,
    bool? existencias,
    int? diasAvisoExistencias,
    bool? modoFacil,
    double? escalaTexto,
    bool? leerEnVoz,
  }) =>
      PreferenciasNotificacion(
        activas: activas ?? this.activas,
        push: push ?? this.push,
        recordatorios: recordatorios ?? this.recordatorios,
        minutosAntes: minutosAntes ?? this.minutosAntes,
        alHorario: alHorario ?? this.alHorario,
        pendientes: pendientes ?? this.pendientes,
        minutosPendiente: minutosPendiente ?? this.minutosPendiente,
        segundoRecordatorio: segundoRecordatorio ?? this.segundoRecordatorio,
        minutosSegundo: minutosSegundo ?? this.minutosSegundo,
        finTratamiento: finTratamiento ?? this.finTratamiento,
        recompensas: recompensas ?? this.recompensas,
        seguimientoFamiliar: seguimientoFamiliar ?? this.seguimientoFamiliar,
        silencio: silencio ?? this.silencio,
        silencioInicio: silencioInicio ?? this.silencioInicio,
        silencioFin: silencioFin ?? this.silencioFin,
        silenciarMedicamentos: silenciarMedicamentos ?? this.silenciarMedicamentos,
        tiposDesactivados: tiposDesactivados ?? this.tiposDesactivados,
        recordatoriosEnDispositivo: recordatoriosEnDispositivo ?? this.recordatoriosEnDispositivo,
        citas: citas ?? this.citas,
        existencias: existencias ?? this.existencias,
        diasAvisoExistencias: diasAvisoExistencias ?? this.diasAvisoExistencias,
        modoFacil: modoFacil ?? this.modoFacil,
        escalaTexto: escalaTexto ?? this.escalaTexto,
        leerEnVoz: leerEnVoz ?? this.leerEnVoz,
      );

  /// Valida rangos (por ejemplo, el segundo recordatorio va después del primero).
  String? validar() {
    if (!opcionesAnticipacion.contains(minutosAntes)) return 'Elige una anticipación válida.';
    if (minutosPendiente < 5 || minutosPendiente > 120) return 'Elige un tiempo de dosis pendiente válido.';
    if (segundoRecordatorio && minutosSegundo <= minutosPendiente) {
      return 'El segundo recordatorio debe llegar después del aviso de dosis pendiente.';
    }
    if (silencioInicio < 0 || silencioInicio >= 1440 || silencioFin < 0 || silencioFin >= 1440) {
      return 'Revisa el horario de silencio.';
    }
    if (diasAvisoExistencias < 1 || diasAvisoExistencias > 30) return 'Elige con cuántos días de anticipación avisar.';
    if (escalaTexto < 1.0 || escalaTexto > 1.6) return 'Elige un tamaño de letra válido.';
    return null;
  }
}
