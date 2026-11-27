/// Reporte de salud y tratamiento que la persona puede exportar en PDF.
/// Es una vista calculada: no se guarda, se arma con los datos del periodo elegido.
library;

/// Periodo que cubre el reporte.
enum PeriodoReporte { semana, mes, trimestre, todo }

extension PeriodoReporteX on PeriodoReporte {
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
enum SeccionReporte { medicamentos, historial, agua, comidas, observaciones, red, progreso }

extension SeccionReporteX on SeccionReporte {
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

class OpcionesReporte {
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

  final PeriodoReporte periodo;
  final Set<SeccionReporte> secciones;

  bool incluye(SeccionReporte s) => secciones.contains(s);

  OpcionesReporte copiarCon({PeriodoReporte? periodo, Set<SeccionReporte>? secciones}) =>
      OpcionesReporte(periodo: periodo ?? this.periodo, secciones: secciones ?? this.secciones);
}

/// Estado de una dosis tal como se muestra en el reporte.
enum EstadoDosisReporte { tomada, omitida, sinRegistrar }

extension EstadoDosisReporteX on EstadoDosisReporte {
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

class DatosPacienteReporte {
  const DatosPacienteReporte({
    required this.nombre,
    required this.correo,
    this.edad,
    this.fechaNacimiento,
    this.zonaHoraria,
  });

  final String nombre;
  final String correo;
  final int? edad;
  final DateTime? fechaNacimiento;
  final String? zonaHoraria;
}

/// Totales del periodo.
class ResumenReporte {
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

  final int programadas;
  final int tomadas;
  final int omitidas;
  final int sinRegistrar;

  /// Tomadas dentro de ±30 minutos de su horario.
  final int aTiempo;
  final int diasConTomas;
  final int diasCompletos;
  final int rachaActual;
  final int mejorRacha;

  /// Porcentaje de dosis tomadas (0 a 100).
  double get cumplimiento => programadas == 0 ? 0 : tomadas * 100 / programadas;

  double get puntualidad => tomadas == 0 ? 0 : aTiempo * 100 / tomadas;
}

/// Un punto de la gráfica de cumplimiento (un día o una semana).
class PuntoCumplimiento {
  const PuntoCumplimiento({
    required this.etiqueta,
    required this.desde,
    required this.programadas,
    required this.tomadas,
  });

  final String etiqueta;
  final DateTime desde;
  final int programadas;
  final int tomadas;

  double? get porcentaje => programadas == 0 ? null : tomadas * 100 / programadas;
}

class FilaMedicamentoReporte {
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

  final String nombre;
  final String dosis;
  final String horarios;
  final String frecuencia;
  final String duracion;
  final DateTime inicio;
  final DateTime? fin;
  final bool activo;
  final String? indicacion;
  final String? existencias;
  final String? notas;

  /// Dosis del periodo de este medicamento.
  final int programadas;
  final int tomadas;

  double? get cumplimiento => programadas == 0 ? null : tomadas * 100 / programadas;
}

class FilaTomaReporte {
  const FilaTomaReporte({
    required this.programada,
    required this.medicamento,
    required this.dosis,
    required this.estado,
    this.registradaEn,
    this.corregida = false,
  });

  final DateTime programada;
  final String medicamento;
  final String dosis;
  final EstadoDosisReporte estado;
  final DateTime? registradaEn;
  final bool corregida;

  /// Minutos entre la hora programada y el registro (positivo = después).
  int? get diferenciaMinutos => registradaEn?.difference(programada).inMinutes;

  bool get aTiempo {
    final d = diferenciaMinutos;
    return estado == EstadoDosisReporte.tomada && d != null && d.abs() <= 30;
  }
}

class FilaAguaReporte {
  const FilaAguaReporte({required this.fecha, required this.consumidoMl, required this.metaMl});

  final DateTime fecha;
  final int consumidoMl;
  final int metaMl;

  bool get cumplida => metaMl > 0 && consumidoMl >= metaMl;
}

class FilaComidaReporte {
  const FilaComidaReporte({required this.fecha, required this.tipo, required this.descripcion});

  final DateTime fecha;
  final String tipo;
  final String descripcion;
}

class FilaObservacionReporte {
  const FilaObservacionReporte({
    required this.fecha,
    required this.profesional,
    required this.texto,
    this.medicamento,
  });

  final DateTime fecha;
  final String profesional;
  final String texto;
  final String? medicamento;
}

class FilaPersonaReporte {
  const FilaPersonaReporte({required this.nombre, required this.detalle, this.comparte = const []});

  final String nombre;
  final String detalle;
  final List<String> comparte;
}

class FilaLogroReporte {
  const FilaLogroReporte({required this.titulo, this.fecha});

  final String titulo;
  final DateTime? fecha;
}

class ProgresoReporte {
  const ProgresoReporte({
    required this.puntos,
    required this.nivel,
    required this.nombreNivel,
    required this.logros,
  });

  final int puntos;
  final int nivel;
  final String nombreNivel;
  final List<FilaLogroReporte> logros;
}

/// Todo lo que lleva el PDF.
class ReporteSalud {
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

  final DateTime generadoEn;
  final DateTime desde;
  final DateTime hasta;
  final OpcionesReporte opciones;
  final DatosPacienteReporte paciente;
  final ResumenReporte resumen;

  /// Un punto por día (hasta 31 días) o por semana.
  final List<PuntoCumplimiento> grafica;
  final bool graficaSemanal;

  final List<FilaMedicamentoReporte> medicamentos;

  /// De la más reciente a la más antigua.
  final List<FilaTomaReporte> tomas;

  /// Cuántas tomas no caben en el PDF (las más antiguas).
  final int tomasOmitidasPorLimite;

  final List<FilaAguaReporte> agua;
  final int metaAguaMl;
  final List<FilaComidaReporte> comidas;
  final List<FilaObservacionReporte> observaciones;
  final List<FilaPersonaReporte> cuidadores;
  final List<FilaPersonaReporte> profesionales;
  final ProgresoReporte? progreso;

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
