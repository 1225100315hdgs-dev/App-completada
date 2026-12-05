/// Reporte de salud y tratamiento que la persona puede exportar en PDF.
/// Es una vista calculada: no se guarda, se arma con los datos del periodo elegido.
library;

/// Periodo que cubre el reporte.
enum PeriodoReporte {
  /// Período reporte: semana.
  semana,
  /// Período reporte: mes.
  mes,
  /// Período reporte: trimestre.
  trimestre,
  /// Período reporte: todo.
  todo,
}

/// Funciones auxiliares de [PeriodoReporte].
extension PeriodoReporteX on PeriodoReporte {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case PeriodoReporte.semana:
        return 'Últimos 7 días';
      case PeriodoReporte.mes:
        return 'Últimos 30 días';
      case PeriodoReporte.trimestre:
        return 'Últimos 3 meses';
      case PeriodoReporte.todo:
        return 'Todo el historial';
    }
  }

  /// Corta de [PeriodoReporteX].
  String get corta {
    switch (this) {
      case PeriodoReporte.semana:
        return '7 días';
      case PeriodoReporte.mes:
        return '30 días';
      case PeriodoReporte.trimestre:
        return '3 meses';
      case PeriodoReporte.todo:
        return 'Todo';
    }
  }

  /// Días hacia atrás (null = desde el primer registro).
  int? get dias {
    switch (this) {
      case PeriodoReporte.semana:
        return 7;
      case PeriodoReporte.mes:
        return 30;
      case PeriodoReporte.trimestre:
        return 90;
      case PeriodoReporte.todo:
        return null;
    }
  }
}

/// Partes opcionales del reporte. El resumen y los datos de la persona siempre van.
enum SeccionReporte {
  /// Sección reporte: medicamentos.
  medicamentos,
  /// Sección reporte: historial.
  historial,
  /// Sección reporte: agua.
  agua,
  /// Sección reporte: comidas.
  comidas,
  /// Sección reporte: observaciones.
  observaciones,
  /// Sección reporte: red.
  red,
  /// Sección reporte: progreso.
  progreso,
}

/// Funciones auxiliares de [SeccionReporte].
extension SeccionReporteX on SeccionReporte {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case SeccionReporte.medicamentos:
        return 'Medicamentos y horarios';
      case SeccionReporte.historial:
        return 'Historial de tomas';
      case SeccionReporte.agua:
        return 'Consumo de agua';
      case SeccionReporte.comidas:
        return 'Comidas registradas';
      case SeccionReporte.observaciones:
        return 'Observaciones del profesional';
      case SeccionReporte.red:
        return 'Cuidadores y profesionales';
      case SeccionReporte.progreso:
        return 'Progreso y logros';
    }
  }

  /// Descripción de este valor para mostrar al usuario.
  String get descripcion {
    switch (this) {
      case SeccionReporte.medicamentos:
        return 'Dosis, horarios, duración y cumplimiento de cada uno.';
      case SeccionReporte.historial:
        return 'Cada dosis: tomada, omitida o sin registrar.';
      case SeccionReporte.agua:
        return 'Vasos por día frente a tu meta.';
      case SeccionReporte.comidas:
        return 'Desayuno, comida, cena y colaciones.';
      case SeccionReporte.observaciones:
        return 'Notas que dejó tu profesional de salud.';
      case SeccionReporte.red:
        return 'Quién te acompaña y qué información comparte.';
      case SeccionReporte.progreso:
        return 'Puntos, nivel e insignias.';
    }
  }
}

/// Opciones reporte de [SeccionReporteX].
class OpcionesReporte {
  /// Crea [OpcionesReporte] con los datos indicados.
  const OpcionesReporte({
    this.periodo = PeriodoReporte.mes,
    this.secciones = const {
      SeccionReporte.medicamentos,
      SeccionReporte.historial,
      SeccionReporte.agua,
      SeccionReporte.comidas,
      SeccionReporte.observaciones,
      SeccionReporte.red,
      SeccionReporte.progreso,
    },
  });

  /// Período de [OpcionesReporte].
  final PeriodoReporte periodo;
  /// Secciones de [OpcionesReporte].
  final Set<SeccionReporte> secciones;

  /// Devuelve incluye (operación de [OpcionesReporte]).
  bool incluye(SeccionReporte s) => secciones.contains(s);

  /// Devuelve una copia con los campos indicados cambiados.
  OpcionesReporte copiarCon({PeriodoReporte? periodo, Set<SeccionReporte>? secciones}) =>
      OpcionesReporte(periodo: periodo ?? this.periodo, secciones: secciones ?? this.secciones);
}

/// Estado de una dosis tal como se muestra en el reporte.
enum EstadoDosisReporte {
  /// Estado dosis reporte: tomada.
  tomada,
  /// Estado dosis reporte: omitida.
  omitida,
  /// Estado dosis reporte: sin registrar.
  sinRegistrar,
}

/// Funciones auxiliares de [EstadoDosisReporte].
extension EstadoDosisReporteX on EstadoDosisReporte {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case EstadoDosisReporte.tomada:
        return 'Tomada';
      case EstadoDosisReporte.omitida:
        return 'Omitida';
      case EstadoDosisReporte.sinRegistrar:
        return 'Sin registrar';
    }
  }
}

/// Datos paciente reporte.
class DatosPacienteReporte {
  /// Crea [DatosPacienteReporte] con los datos indicados.
  const DatosPacienteReporte({
    required this.nombre,
    required this.correo,
    this.edad,
    this.fechaNacimiento,
    this.zonaHoraria,
  });

  /// Nombre que se muestra.
  final String nombre;
  /// Correo electrónico de [DatosPacienteReporte].
  final String correo;
  /// Edad en años.
  final int? edad;
  /// Fecha nacimiento de [DatosPacienteReporte].
  final DateTime? fechaNacimiento;
  /// Zona horaria de [DatosPacienteReporte].
  final String? zonaHoraria;
}

/// Totales del periodo.
class ResumenReporte {
  /// Crea [ResumenReporte] con los datos indicados.
  const ResumenReporte({
    required this.programadas,
    required this.tomadas,
    required this.omitidas,
    required this.sinRegistrar,
    required this.aTiempo,
    required this.diasConTomas,
    required this.diasCompletos,
    required this.rachaActual,
    required this.mejorRacha,
  });

  /// Número de tomas programadas.
  final int programadas;
  /// Número de tomas registradas como tomadas.
  final int tomadas;
  /// Número de tomas omitidas.
  final int omitidas;
  /// Sin registrar de [ResumenReporte].
  final int sinRegistrar;

  /// Tomadas dentro de ±30 minutos de su horario.
  final int aTiempo;
  /// Número de días con tomas.
  final int diasConTomas;
  /// Número de días con todas las tomas cumplidas.
  final int diasCompletos;
  /// Racha actual de [ResumenReporte].
  final int rachaActual;
  /// Mejor racha de [ResumenReporte].
  final int mejorRacha;

  /// Porcentaje de dosis tomadas (0 a 100).
  double get cumplimiento => programadas == 0 ? 0 : tomadas * 100 / programadas;

  /// Puntualidad de [ResumenReporte].
  double get puntualidad => tomadas == 0 ? 0 : aTiempo * 100 / tomadas;
}

/// Un punto de la gráfica de cumplimiento (un día o una semana).
class PuntoCumplimiento {
  /// Crea [PuntoCumplimiento] con los datos indicados.
  const PuntoCumplimiento({
    required this.etiqueta,
    required this.desde,
    required this.programadas,
    required this.tomadas,
  });

  /// Etiqueta visible de [PuntoCumplimiento].
  final String etiqueta;
  /// Fecha de inicio del periodo.
  final DateTime desde;
  /// Número de tomas programadas.
  final int programadas;
  /// Número de tomas registradas como tomadas.
  final int tomadas;

  /// Porcentaje de [PuntoCumplimiento].
  double? get porcentaje => programadas == 0 ? null : tomadas * 100 / programadas;
}

/// Fila medicamento reporte.
class FilaMedicamentoReporte {
  /// Crea [FilaMedicamentoReporte] con los datos indicados.
  const FilaMedicamentoReporte({
    required this.nombre,
    required this.dosis,
    required this.horarios,
    required this.frecuencia,
    required this.duracion,
    required this.inicio,
    required this.activo,
    required this.programadas,
    required this.tomadas,
    this.fin,
    this.indicacion,
    this.existencias,
    this.notas,
  });

  /// Nombre que se muestra.
  final String nombre;
  /// Dosis indicada de [FilaMedicamentoReporte].
  final String dosis;
  /// Horarios de las tomas.
  final String horarios;
  /// Frecuencia de [FilaMedicamentoReporte].
  final String frecuencia;
  /// Duración de [FilaMedicamentoReporte].
  final String duracion;
  /// Fecha y hora: inicio.
  final DateTime inicio;
  /// Fin de [FilaMedicamentoReporte].
  final DateTime? fin;
  /// Indica si está activo.
  final bool activo;
  /// Indicación de [FilaMedicamentoReporte].
  final String? indicacion;
  /// Existencias de [FilaMedicamentoReporte].
  final String? existencias;
  /// Notas opcionales de [FilaMedicamentoReporte].
  final String? notas;

  /// Dosis del periodo de este medicamento.
  final int programadas;
  /// Número de tomas registradas como tomadas.
  final int tomadas;

  /// Cumplimiento de [FilaMedicamentoReporte].
  double? get cumplimiento => programadas == 0 ? null : tomadas * 100 / programadas;
}

/// Fila toma reporte.
class FilaTomaReporte {
  /// Crea [FilaTomaReporte] con los datos indicados.
  const FilaTomaReporte({
    required this.programada,
    required this.medicamento,
    required this.dosis,
    required this.estado,
    this.registradaEn,
    this.corregida = false,
  });

  /// Fecha y hora: programada.
  final DateTime programada;
  /// Medicamento relacionado de [FilaTomaReporte].
  final String medicamento;
  /// Dosis indicada de [FilaTomaReporte].
  final String dosis;
  /// Estado actual de [FilaTomaReporte].
  final EstadoDosisReporte estado;
  /// Fecha y hora: registrada en.
  final DateTime? registradaEn;
  /// Indica si está corregida.
  final bool corregida;

  /// Minutos entre la hora programada y el registro (positivo = después).
  int? get diferenciaMinutos => registradaEn?.difference(programada).inMinutes;

  /// Indica si está a tiempo.
  bool get aTiempo {
    final d = diferenciaMinutos;
    return estado == EstadoDosisReporte.tomada && d != null && d.abs() <= 30;
  }
}

/// Fila agua reporte.
class FilaAguaReporte {
  /// Crea [FilaAguaReporte] con los datos indicados.
  const FilaAguaReporte({required this.fecha, required this.consumidoMl, required this.metaMl});

  /// Fecha del registro.
  final DateTime fecha;
  /// Consumido ml de [FilaAguaReporte].
  final int consumidoMl;
  /// Meta ml de [FilaAguaReporte].
  final int metaMl;

  /// Indica si está cumplida.
  bool get cumplida => metaMl > 0 && consumidoMl >= metaMl;
}

/// Fila comida reporte.
class FilaComidaReporte {
  /// Crea [FilaComidaReporte] con los datos indicados.
  const FilaComidaReporte({required this.fecha, required this.tipo, required this.descripcion});

  /// Fecha del registro.
  final DateTime fecha;
  /// Tipo o categoría.
  final String tipo;
  /// Descripción breve de [FilaComidaReporte].
  final String descripcion;
}

/// Fila observación reporte.
class FilaObservacionReporte {
  /// Crea [FilaObservacionReporte] con los datos indicados.
  const FilaObservacionReporte({
    required this.fecha,
    required this.profesional,
    required this.texto,
    this.medicamento,
  });

  /// Fecha del registro.
  final DateTime fecha;
  /// Profesional de [FilaObservacionReporte].
  final String profesional;
  /// Texto que se muestra.
  final String texto;
  /// Medicamento relacionado de [FilaObservacionReporte].
  final String? medicamento;
}

/// Fila persona reporte.
class FilaPersonaReporte {
  /// Crea [FilaPersonaReporte] con los datos indicados.
  const FilaPersonaReporte({required this.nombre, required this.detalle, this.comparte = const []});

  /// Nombre que se muestra.
  final String nombre;
  /// Detalle adicional de [FilaPersonaReporte].
  final String detalle;
  /// Comparte de [FilaPersonaReporte].
  final List<String> comparte;
}

/// Fila logro reporte.
class FilaLogroReporte {
  /// Crea [FilaLogroReporte] con los datos indicados.
  const FilaLogroReporte({required this.titulo, this.fecha});

  /// Título que se muestra.
  final String titulo;
  /// Fecha del registro.
  final DateTime? fecha;
}

/// Progreso reporte de [FilaLogroReporte].
class ProgresoReporte {
  /// Crea [ProgresoReporte] con los datos indicados.
  const ProgresoReporte({
    required this.puntos,
    required this.nivel,
    required this.nombreNivel,
    required this.logros,
  });

  /// Puntos acumulados de [ProgresoReporte].
  final int puntos;
  /// Nivel de [ProgresoReporte].
  final int nivel;
  /// Nombre nivel de [ProgresoReporte].
  final String nombreNivel;
  /// Logros obtenidos de [ProgresoReporte].
  final List<FilaLogroReporte> logros;
}

/// Todo lo que lleva el PDF.
class ReporteSalud {
  /// Crea [ReporteSalud] con los datos indicados.
  const ReporteSalud({
    required this.generadoEn,
    required this.desde,
    required this.hasta,
    required this.opciones,
    required this.paciente,
    required this.resumen,
    required this.grafica,
    required this.graficaSemanal,
    this.medicamentos = const [],
    this.tomas = const [],
    this.tomasOmitidasPorLimite = 0,
    this.agua = const [],
    this.metaAguaMl = 0,
    this.comidas = const [],
    this.observaciones = const [],
    this.cuidadores = const [],
    this.profesionales = const [],
    this.progreso,
  });

  /// Máximo de filas del historial de tomas en el PDF.
  static const int limiteTomas = 600;

  /// Fecha y hora: generado en.
  final DateTime generadoEn;
  /// Fecha de inicio del periodo.
  final DateTime desde;
  /// Fecha de fin del periodo.
  final DateTime hasta;
  /// Opciones disponibles de [ReporteSalud].
  final OpcionesReporte opciones;
  /// Paciente relacionado de [ReporteSalud].
  final DatosPacienteReporte paciente;
  /// Resumen de [ReporteSalud].
  final ResumenReporte resumen;

  /// Un punto por día (hasta 31 días) o por semana.
  final List<PuntoCumplimiento> grafica;
  /// Indica si está gráfica semanal.
  final bool graficaSemanal;

  /// Medicamentos incluidos de [ReporteSalud].
  final List<FilaMedicamentoReporte> medicamentos;

  /// De la más reciente a la más antigua.
  final List<FilaTomaReporte> tomas;

  /// Cuántas tomas no caben en el PDF (las más antiguas).
  final int tomasOmitidasPorLimite;

  /// Agua de [ReporteSalud].
  final List<FilaAguaReporte> agua;
  /// Meta agua ml.
  final int metaAguaMl;
  /// Comidas de [ReporteSalud].
  final List<FilaComidaReporte> comidas;
  /// Observaciones de [ReporteSalud].
  final List<FilaObservacionReporte> observaciones;
  /// Cuidadores incluidos de [ReporteSalud].
  final List<FilaPersonaReporte> cuidadores;
  /// Profesionales de [ReporteSalud].
  final List<FilaPersonaReporte> profesionales;
  /// Progreso de [ReporteSalud].
  final ProgresoReporte? progreso;

  /// Indica si está sin datos.
  bool get sinDatos => resumen.programadas == 0 && medicamentos.isEmpty;

  /// Nombre de archivo sugerido, sin acentos ni espacios.
  String get nombreArchivo {
    String dos(int n) => n.toString().padLeft(2, '0');
    final f = '${generadoEn.year}-${dos(generadoEn.month)}-${dos(generadoEn.day)}';
    const desde = 'áéíóúüñÁÉÍÓÚÜÑ';
    const hacia = 'aeiouunAEIOUUN';
    var limpio = paciente.nombre.trim();
    for (var i = 0; i < desde.length; i++) {
      limpio = limpio.replaceAll(desde[i], hacia[i]);
    }
    limpio = limpio.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
    return 'MediHora_reporte_${limpio.isEmpty ? 'paciente' : limpio}_$f.pdf';
  }
}
