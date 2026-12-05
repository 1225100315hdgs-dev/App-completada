// Catálogos de la sección "Mi progreso y recompensas".
// Los administra el administrador (puntos y si están activos).

/// Qué se mide para desbloquear un logro.
enum CriterioLogro {
  /// Criterio logro: dosis registradas.
  dosisRegistradas,
  /// Criterio logro: días completos.
  diasCompletos,
  /// Criterio logro: racha días.
  rachaDias,
  /// Criterio logro: tomas atiempo.
  tomasATiempo,
  /// Criterio logro: días meta agua.
  diasMetaAgua,
  /// Criterio logro: vasos con medicina.
  vasosConMedicina,
}

/// Funciones auxiliares de [CriterioLogro].
extension CriterioLogroX on CriterioLogro {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case CriterioLogro.dosisRegistradas:
        return 'Dosis registradas';
      case CriterioLogro.diasCompletos:
        return 'Días completos';
      case CriterioLogro.rachaDias:
        return 'Días seguidos';
      case CriterioLogro.tomasATiempo:
        return 'Dosis a tiempo';
      case CriterioLogro.diasMetaAgua:
        return 'Días con meta de agua';
      case CriterioLogro.vasosConMedicina:
        return 'Vasos de agua con medicina';
    }
  }
}

/// Un logro (insignia) del catálogo. Corresponde a la tabla `achievements`.
class DefinicionLogro {
  /// Crea [DefinicionLogro] con los datos indicados.
  const DefinicionLogro({
    required this.codigo,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.criterio,
    required this.meta,
    required this.puntos,
    this.activo = true,
  });

  /// Identificador estable (también es la clave en la base de datos).
  final String codigo;
  /// Título que se muestra.
  final String titulo;
  /// Descripción breve de [DefinicionLogro].
  final String descripcion;

  /// Nombre del icono (ver `iconoDeNombre` en la capa de presentación).
  final String icono;
  /// Criterio de [DefinicionLogro].
  final CriterioLogro criterio;
  /// Meta u objetivo.
  final int meta;

  /// Puntos de bono al desbloquearlo.
  final int puntos;
  /// Indica si está activo.
  final bool activo;

  /// Devuelve una copia con los campos indicados cambiados.
  DefinicionLogro copiarCon({int? puntos, bool? activo, String? titulo, String? descripcion}) =>
      DefinicionLogro(
        codigo: codigo,
        titulo: titulo ?? this.titulo,
        descripcion: descripcion ?? this.descripcion,
        icono: icono,
        criterio: criterio,
        meta: meta,
        puntos: puntos ?? this.puntos,
        activo: activo ?? this.activo,
      );
}

/// Recompensa simbólica que se desbloquea al juntar puntos. Tabla `rewards`.
class Recompensa {
  /// Crea [Recompensa] con los datos indicados.
  const Recompensa({
    required this.codigo,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.puntosRequeridos,
    this.activo = true,
  });

  /// Código de [Recompensa].
  final String codigo;
  /// Título que se muestra.
  final String titulo;
  /// Descripción breve de [Recompensa].
  final String descripcion;
  /// Ícono que se muestra.
  final String icono;
  /// Número de puntos requeridos.
  final int puntosRequeridos;
  /// Indica si está activo.
  final bool activo;

  /// Devuelve una copia con los campos indicados cambiados.
  Recompensa copiarCon({int? puntosRequeridos, bool? activo}) => Recompensa(
        codigo: codigo,
        titulo: titulo,
        descripcion: descripcion,
        icono: icono,
        puntosRequeridos: puntosRequeridos ?? this.puntosRequeridos,
        activo: activo ?? this.activo,
      );
}

/// Catálogo inicial de logros (el mismo que siembra el script SQL).
const List<DefinicionLogro> logrosPredeterminados = [
  DefinicionLogro(
    codigo: 'primera_dosis',
    titulo: 'Primer paso',
    descripcion: 'Registra tu primera dosis tomada.',
    icono: 'flag',
    criterio: CriterioLogro.dosisRegistradas,
    meta: 1,
    puntos: 10,
  ),
  DefinicionLogro(
    codigo: 'primer_dia',
    titulo: 'Primer día completo',
    descripcion: 'Completa todas las tomas de un día.',
    icono: 'today',
    criterio: CriterioLogro.diasCompletos,
    meta: 1,
    puntos: 20,
  ),
  DefinicionLogro(
    codigo: 'racha_3',
    titulo: 'Tres días seguidos',
    descripcion: 'Cumple tu tratamiento 3 días consecutivos.',
    icono: 'fire',
    criterio: CriterioLogro.rachaDias,
    meta: 3,
    puntos: 30,
  ),
  DefinicionLogro(
    codigo: 'racha_7',
    titulo: 'Semana perfecta',
    descripcion: 'Cumple tu tratamiento 7 días consecutivos.',
    icono: 'star',
    criterio: CriterioLogro.rachaDias,
    meta: 7,
    puntos: 70,
  ),
  DefinicionLogro(
    codigo: 'racha_30',
    titulo: 'Un mes de constancia',
    descripcion: 'Cumple tu tratamiento 30 días consecutivos.',
    icono: 'trophy',
    criterio: CriterioLogro.rachaDias,
    meta: 30,
    puntos: 300,
  ),
  DefinicionLogro(
    codigo: 'dosis_100',
    titulo: '100 dosis',
    descripcion: 'Registra 100 dosis tomadas.',
    icono: 'medal',
    criterio: CriterioLogro.dosisRegistradas,
    meta: 100,
    puntos: 150,
  ),
  DefinicionLogro(
    codigo: 'puntual_10',
    titulo: 'Puntual',
    descripcion: 'Confirma 10 dosis dentro de los 30 minutos de su hora.',
    icono: 'alarm',
    criterio: CriterioLogro.tomasATiempo,
    meta: 10,
    puntos: 50,
  ),
  DefinicionLogro(
    codigo: 'agua_3',
    titulo: 'Bien hidratado',
    descripcion: 'Cumple tu meta de agua 3 días.',
    icono: 'water',
    criterio: CriterioLogro.diasMetaAgua,
    meta: 3,
    puntos: 30,
  ),
  DefinicionLogro(
    codigo: 'agua_medicina_5',
    titulo: 'Agua con medicina',
    descripcion: 'Acompaña 5 tomas con un vaso de agua.',
    icono: 'glass',
    criterio: CriterioLogro.vasosConMedicina,
    meta: 5,
    puntos: 20,
  ),
];

/// Recompensas predeterminadas de [Recompensa].
const List<Recompensa> recompensasPredeterminadas = [
  Recompensa(
    codigo: 'insignia_bronce',
    titulo: 'Insignia de bronce',
    descripcion: 'Tus primeros 100 puntos de constancia.',
    icono: 'bronze',
    puntosRequeridos: 100,
  ),
  Recompensa(
    codigo: 'insignia_plata',
    titulo: 'Insignia de plata',
    descripcion: '300 puntos: el hábito ya está en marcha.',
    icono: 'silver',
    puntosRequeridos: 300,
  ),
  Recompensa(
    codigo: 'insignia_oro',
    titulo: 'Insignia de oro',
    descripcion: '700 puntos de cuidado constante.',
    icono: 'gold',
    puntosRequeridos: 700,
  ),
  Recompensa(
    codigo: 'diploma_constancia',
    titulo: 'Diploma de constancia',
    descripcion: '1200 puntos. ¡Compártelo con tu familia!',
    icono: 'diploma',
    puntosRequeridos: 1200,
  ),
  Recompensa(
    codigo: 'leyenda',
    titulo: 'Leyenda MediHora',
    descripcion: '2500 puntos de compromiso con tu salud.',
    icono: 'crown',
    puntosRequeridos: 2500,
  ),
];
