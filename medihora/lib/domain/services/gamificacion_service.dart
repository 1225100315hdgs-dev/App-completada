import '../../core/fechas.dart';
import '../entities/consumo_agua.dart';
import '../entities/gamificacion.dart';
import '../entities/toma.dart';
import '../value_objects/estados.dart';

/// Reglas de puntos. Son las mismas que aplica el trigger de Supabase
/// (`otorgar_puntos_por_toma`), así el cliente y el servidor coinciden.
class ReglasPuntos {
  /// Dosis indicada de [ReglasPuntos].
  static const int dosis = 10;
  /// Bono atiempo de [ReglasPuntos].
  static const int bonoATiempo = 5;
  /// Día completo de [ReglasPuntos].
  static const int diaCompleto = 20;
  /// Número de reto semanal días.
  static const int retoSemanalDias = 50;
  /// Reto semanal puntual.
  static const int retoSemanalPuntual = 30;
  /// Días para reto semanal.
  static const int diasParaRetoSemanal = 5;
  /// Dosis atiempo para reto.
  static const int dosisATiempoParaReto = 10;
  /// Ventana atiempo de [ReglasPuntos].
  static const Duration ventanaATiempo = Duration(minutes: 30);

  /// Puntos mínimos de cada nivel.
  static const List<int> umbralesNivel = [0, 100, 250, 500, 900, 1500, 2500, 4000];
  /// Nombres nivel de [ReglasPuntos].
  static const List<String> nombresNivel = [
    'Inicio',
    'Constante',
    'Comprometido',
    'Disciplinado',
    'Experto',
    'Maestro',
    'Leyenda',
    'Inspiración',
  ];
}

/// Valores posibles de tipo movimiento.
enum TipoMovimiento {
  /// Tipo movimiento: dosis.
  dosis,
  /// Tipo movimiento: día completo.
  diaCompleto,
  /// Tipo movimiento: reto semanal.
  retoSemanal,
  /// Tipo movimiento: logro.
  logro,
}

/// Una entrada del historial de puntos. [clave] es única: una misma dosis,
/// día o logro nunca suma dos veces.
class MovimientoPuntos {
  /// Crea [MovimientoPuntos] con los datos indicados.
  const MovimientoPuntos({
    required this.clave,
    required this.fecha,
    required this.puntos,
    required this.motivo,
    required this.tipo,
  });

  /// Clave interna (identificador estable).
  final String clave;
  /// Fecha del registro.
  final DateTime fecha;
  /// Puntos acumulados de [MovimientoPuntos].
  final int puntos;
  /// Motivo de [MovimientoPuntos].
  final String motivo;
  /// Tipo o categoría.
  final TipoMovimiento tipo;
}

/// Nivel de [MovimientoPuntos].
class Nivel {
  /// Crea [Nivel] con los datos indicados.
  const Nivel({
    required this.numero,
    required this.nombre,
    required this.minimo,
    this.siguiente,
  });

  /// Número de [Nivel].
  final int numero;
  /// Nombre que se muestra.
  final String nombre;
  /// Mínimo de [Nivel].
  final int minimo;

  /// Puntos del siguiente nivel (null en el último).
  final int? siguiente;

  /// Avance dentro del nivel, de 0 a 1.
  double avance(int puntos) {
    final s = siguiente;
    if (s == null) return 1;
    return ((puntos - minimo) / (s - minimo)).clamp(0.0, 1.0);
  }

  /// Devuelve de (operación de [Nivel]).
  static Nivel de(int puntos) {
    final u = ReglasPuntos.umbralesNivel;
    var i = 0;
    while (i + 1 < u.length && puntos >= u[i + 1]) {
      i++;
    }
    return Nivel(
      numero: i + 1,
      nombre: ReglasPuntos.nombresNivel[i],
      minimo: u[i],
      siguiente: i + 1 < u.length ? u[i + 1] : null,
    );
  }
}

/// Estado logro de [Nivel].
class EstadoLogro {
  /// Crea [EstadoLogro] con los datos indicados.
  const EstadoLogro({
    required this.definicion,
    required this.progreso,
    this.desbloqueadoEn,
  });

  /// Definición de [EstadoLogro].
  final DefinicionLogro definicion;

  /// Valor actual del criterio (se limita a la meta al mostrarlo).
  final int progreso;
  /// Fecha y hora: desbloqueado en.
  final DateTime? desbloqueadoEn;

  /// Indica si está desbloqueado.
  bool get desbloqueado => desbloqueadoEn != null;
  /// Avance de [EstadoLogro].
  double get avance =>
      definicion.meta <= 0 ? 1 : (progreso / definicion.meta).clamp(0.0, 1.0);
}

/// Estado recompensa de [EstadoLogro].
class EstadoRecompensa {
  /// Crea [EstadoRecompensa] con los datos indicados.
  const EstadoRecompensa({required this.recompensa, this.desbloqueadaEn});

  /// Recompensa de [EstadoRecompensa].
  final Recompensa recompensa;
  /// Fecha y hora: desbloqueada en.
  final DateTime? desbloqueadaEn;

  /// Indica si está desbloqueada.
  bool get desbloqueada => desbloqueadaEn != null;
}

/// Valores posibles de período reto.
enum PeriodoReto {
  /// Período reto: diario.
  diario,
  /// Período reto: semanal.
  semanal,
}

/// Reto de [PeriodoReto].
class Reto {
  /// Crea [Reto] con los datos indicados.
  const Reto({
    required this.titulo,
    required this.descripcion,
    required this.periodo,
    required this.actual,
    required this.meta,
    required this.puntos,
  });

  /// Título que se muestra.
  final String titulo;
  /// Descripción breve de [Reto].
  final String descripcion;
  /// Período de [Reto].
  final PeriodoReto periodo;
  /// Actual de [Reto].
  final int actual;
  /// Meta u objetivo.
  final int meta;
  /// Puntos acumulados de [Reto].
  final int puntos;

  /// Indica si está completado.
  bool get completado => meta > 0 && actual >= meta;
  /// Indica si está aplica.
  bool get aplica => meta > 0;
  /// Avance de [Reto].
  double get avance => meta <= 0 ? 0 : (actual / meta).clamp(0.0, 1.0);
}

/// Cómo fue un día (para el calendario de logros).
class DiaProgreso {
  /// Crea [DiaProgreso] con los datos indicados.
  const DiaProgreso({
    required this.fecha,
    required this.programadas,
    required this.tomadas,
    required this.omitidas,
  });

  /// Fecha del registro.
  final DateTime fecha;
  /// Número de tomas programadas.
  final int programadas;
  /// Número de tomas registradas como tomadas.
  final int tomadas;
  /// Número de tomas omitidas.
  final int omitidas;

  /// Indica si está completo.
  bool get completo => programadas > 0 && tomadas == programadas;
}

/// Resultado completo de la gamificación de un paciente.
class ProgresoGamificacion {
  /// Crea [ProgresoGamificacion] con los datos indicados.
  const ProgresoGamificacion({
    required this.puntos,
    required this.nivel,
    required this.movimientos,
    required this.logros,
    required this.recompensas,
    required this.retos,
    required this.rachaActual,
    required this.mejorRacha,
    required this.dias,
    required this.dosisRegistradas,
    required this.dosisATiempo,
    required this.mensaje,
  });

  /// Puntos acumulados de [ProgresoGamificacion].
  final int puntos;
  /// Nivel de [ProgresoGamificacion].
  final Nivel nivel;

  /// Del más reciente al más antiguo.
  final List<MovimientoPuntos> movimientos;
  /// Logros obtenidos de [ProgresoGamificacion].
  final List<EstadoLogro> logros;
  /// Recompensas disponibles de [ProgresoGamificacion].
  final List<EstadoRecompensa> recompensas;
  /// Retos de [ProgresoGamificacion].
  final List<Reto> retos;
  /// Racha actual de [ProgresoGamificacion].
  final int rachaActual;
  /// Mejor racha de [ProgresoGamificacion].
  final int mejorRacha;
  /// Fecha y hora: días.
  final Map<DateTime, DiaProgreso> dias;
  /// Número de dosis registradas.
  final int dosisRegistradas;
  /// Dosis atiempo de [ProgresoGamificacion].
  final int dosisATiempo;
  /// Mensaje que se muestra al usuario.
  final String mensaje;

  /// Logros desbloqueados de [ProgresoGamificacion].
  int get logrosDesbloqueados => logros.where((l) => l.desbloqueado).length;

  /// Vacío de [ProgresoGamificacion].
  static const ProgresoGamificacion vacio = ProgresoGamificacion(
    puntos: 0,
    nivel: Nivel(numero: 1, nombre: 'Inicio', minimo: 0, siguiente: 100),
    movimientos: [],
    logros: [],
    recompensas: [],
    retos: [],
    rachaActual: 0,
    mejorRacha: 0,
    dias: {},
    dosisRegistradas: 0,
    dosisATiempo: 0,
    mensaje: '',
  );
}

/// Calcula puntos, niveles, logros, recompensas y retos a partir de los registros
/// de tomas (vista derivada: nada se captura a mano, así no se puede inflar).
///
/// Reglas de cuidado:
///  - Solo cuentan tomas en "Tomada" con hora de confirmación (registro válido).
///  - Cada toma, día, semana y logro tiene una clave única: no hay puntos dobles.
///  - Una toma omitida nunca resta puntos (no se penaliza el olvido).
///  - Los puntos no cambian el tratamiento: solo reconocen la constancia.
class GamificacionService {
  /// Crea [GamificacionService] con los datos indicados.
  const GamificacionService();

  /// Devuelve toma válida.
  static bool tomaValida(Toma t) =>
      t.estado == EstadoToma.tomada && t.fechaHoraConfirmacion != null;

  /// Confirmada dentro de ±30 min de su hora y sin corrección posterior.
  static bool tomaATiempo(Toma t) {
    final c = t.fechaHoraConfirmacion;
    if (!tomaValida(t) || c == null || t.corregida) return false;
    return c.difference(t.fechaHoraProgramada).abs() <= ReglasPuntos.ventanaATiempo;
  }

  /// Devuelve inicio semana.
  static DateTime inicioSemana(DateTime d) {
    final f = soloFecha(d);
    return sumarDias(f, -(f.weekday - DateTime.monday));
  }

  /// Calcula (operación de [GamificacionService]).
  ProgresoGamificacion calcular({
    required List<Toma> tomas,
    required DateTime ahora,
    Map<String, String> nombresMedicamento = const {},
    List<ConsumoAgua> agua = const [],
    int metaAguaMl = 0,
    List<DefinicionLogro> logros = logrosPredeterminados,
    List<Recompensa> recompensas = recompensasPredeterminadas,
    int? comidasPrincipalesHoy,
  }) {
    final hoy = soloFecha(ahora);
    // Una toma se cuenta una sola vez aunque llegue repetida (misma id).
    final unicas = <String, Toma>{for (final t in tomas) t.id: t}.values.toList();

    // ---- Días (solo hasta hoy) ----
    final porDia = <DateTime, List<Toma>>{};
    for (final t in unicas) {
      final d = soloFecha(t.fechaHoraProgramada);
      if (d.isAfter(hoy)) continue;
      porDia.putIfAbsent(d, () => <Toma>[]).add(t);
    }
    final dias = <DateTime, DiaProgreso>{
      for (final e in porDia.entries)
        e.key: DiaProgreso(
          fecha: e.key,
          programadas: e.value.length,
          tomadas: e.value.where(tomaValida).length,
          omitidas: e.value.where((t) => t.estado == EstadoToma.omitida).length,
        ),
    };

    // Momento en que cada día quedó completo (última confirmación del día).
    final completoEn = <DateTime, DateTime>{};
    for (final e in porDia.entries) {
      if (!(dias[e.key]?.completo ?? false)) continue;
      var ultima = e.key;
      for (final t in e.value) {
        final c = t.fechaHoraConfirmacion!;
        if (c.isAfter(ultima)) ultima = c;
      }
      completoEn[e.key] = ultima;
    }
    final diasCompletos = completoEn.keys.toList()..sort();

    // ---- Tomas válidas en orden de confirmación ----
    final validas = unicas.where(tomaValida).where((t) => !soloFecha(t.fechaHoraProgramada).isAfter(hoy)).toList()
      ..sort((a, b) => a.fechaHoraConfirmacion!.compareTo(b.fechaHoraConfirmacion!));
    final aTiempo = validas.where(tomaATiempo).toList();

    // ---- Racha (recorre los días en orden) ----
    var racha = 0;
    var mejor = 0;
    final rachaAlcanzadaEn = <int, DateTime>{}; // valor de racha -> primer día que se logró
    if (dias.isNotEmpty) {
      var cursor = dias.keys.reduce((a, b) => a.isBefore(b) ? a : b);
      while (!cursor.isAfter(hoy)) {
        final d = dias[cursor];
        final esHoy = cursor == hoy;
        if (d != null && d.completo) {
          racha++;
        } else if (esHoy) {
          if (d != null && d.omitidas > 0) racha = 0;
        } else {
          racha = 0;
        }
        if (racha > mejor) mejor = racha;
        if (racha > 0) rachaAlcanzadaEn.putIfAbsent(racha, () => completoEn[cursor] ?? cursor);
        cursor = sumarDias(cursor, 1);
      }
    }

    // ---- Agua ----
    final aguaPorDia = <DateTime, int>{};
    for (final c in agua) {
      final d = soloFecha(c.fechaHora);
      aguaPorDia[d] = (aguaPorDia[d] ?? 0) + c.mililitros;
    }
    final diasAgua = metaAguaMl <= 0
        ? <DateTime>[]
        : (aguaPorDia.entries.where((e) => e.value >= metaAguaMl).map((e) => e.key).toList()..sort());
    final vasosMedicina = agua.where((c) => c.conMedicina).map((c) => c.fechaHora).toList()..sort();

    // ---- Logros ----
    DateTime? enesimo(List<DateTime> fechas, int n) =>
        n >= 1 && fechas.length >= n ? fechas[n - 1] : null;

    final estadosLogro = <EstadoLogro>[];
    for (final def in logros.where((l) => l.activo)) {
      int progreso;
      DateTime? en;
      switch (def.criterio) {
        case CriterioLogro.dosisRegistradas:
          progreso = validas.length;
          en = enesimo([for (final t in validas) t.fechaHoraConfirmacion!], def.meta);
        case CriterioLogro.tomasATiempo:
          progreso = aTiempo.length;
          en = enesimo([for (final t in aTiempo) t.fechaHoraConfirmacion!], def.meta);
        case CriterioLogro.diasCompletos:
          progreso = diasCompletos.length;
          final n = enesimo(diasCompletos, def.meta);
          en = n == null ? null : completoEn[n];
        case CriterioLogro.rachaDias:
          en = def.meta >= 1 ? rachaAlcanzadaEn[def.meta] : null;
          progreso = en != null ? def.meta : racha;
        case CriterioLogro.diasMetaAgua:
          progreso = diasAgua.length;
          en = enesimo(diasAgua, def.meta);
        case CriterioLogro.vasosConMedicina:
          progreso = vasosMedicina.length;
          en = enesimo(vasosMedicina, def.meta);
      }
      estadosLogro.add(EstadoLogro(definicion: def, progreso: progreso, desbloqueadoEn: en));
    }

    // ---- Movimientos de puntos ----
    final movimientos = <MovimientoPuntos>[];
    for (final t in validas) {
      final puntual = tomaATiempo(t);
      final nombre = nombresMedicamento[t.medicamentoId];
      movimientos.add(MovimientoPuntos(
        clave: 'toma:${t.id}',
        fecha: t.fechaHoraConfirmacion!,
        puntos: ReglasPuntos.dosis + (puntual ? ReglasPuntos.bonoATiempo : 0),
        motivo: '${puntual ? 'Dosis a tiempo' : 'Dosis registrada'}${nombre == null ? '' : ': $nombre'}',
        tipo: TipoMovimiento.dosis,
      ));
    }
    for (final d in diasCompletos) {
      movimientos.add(MovimientoPuntos(
        clave: 'dia:${_fechaClave(d)}',
        fecha: completoEn[d]!,
        puntos: ReglasPuntos.diaCompleto,
        motivo: 'Día completo (${formatoFecha(d)})',
        tipo: TipoMovimiento.diaCompleto,
      ));
    }
    // Retos semanales cumplidos.
    final completosPorSemana = <DateTime, List<DateTime>>{};
    for (final d in diasCompletos) {
      completosPorSemana.putIfAbsent(inicioSemana(d), () => <DateTime>[]).add(completoEn[d]!);
    }
    for (final e in completosPorSemana.entries) {
      final lista = e.value..sort();
      if (lista.length >= ReglasPuntos.diasParaRetoSemanal) {
        movimientos.add(MovimientoPuntos(
          clave: 'semana:${_fechaClave(e.key)}',
          fecha: lista[ReglasPuntos.diasParaRetoSemanal - 1],
          puntos: ReglasPuntos.retoSemanalDias,
          motivo: 'Reto semanal: ${ReglasPuntos.diasParaRetoSemanal} días completos',
          tipo: TipoMovimiento.retoSemanal,
        ));
      }
    }
    final puntualPorSemana = <DateTime, List<DateTime>>{};
    for (final t in aTiempo) {
      puntualPorSemana
          .putIfAbsent(inicioSemana(t.fechaHoraProgramada), () => <DateTime>[])
          .add(t.fechaHoraConfirmacion!);
    }
    for (final e in puntualPorSemana.entries) {
      final lista = e.value..sort();
      if (lista.length >= ReglasPuntos.dosisATiempoParaReto) {
        movimientos.add(MovimientoPuntos(
          clave: 'puntual:${_fechaClave(e.key)}',
          fecha: lista[ReglasPuntos.dosisATiempoParaReto - 1],
          puntos: ReglasPuntos.retoSemanalPuntual,
          motivo: 'Reto semanal: ${ReglasPuntos.dosisATiempoParaReto} dosis a tiempo',
          tipo: TipoMovimiento.retoSemanal,
        ));
      }
    }
    for (final l in estadosLogro) {
      final en = l.desbloqueadoEn;
      if (en == null || l.definicion.puntos <= 0) continue;
      movimientos.add(MovimientoPuntos(
        clave: 'logro:${l.definicion.codigo}',
        fecha: en,
        puntos: l.definicion.puntos,
        motivo: 'Logro: ${l.definicion.titulo}',
        tipo: TipoMovimiento.logro,
      ));
    }

    // Defensa extra: una clave solo cuenta una vez.
    final unicos = <String, MovimientoPuntos>{};
    for (final m in movimientos) {
      unicos.putIfAbsent(m.clave, () => m);
    }
    final ordenados = unicos.values.toList()..sort((a, b) => a.fecha.compareTo(b.fecha));
    final total = ordenados.fold<int>(0, (s, m) => s + m.puntos);

    // ---- Recompensas: se desbloquean cuando el acumulado cruza su umbral ----
    final estadosRecompensa = <EstadoRecompensa>[];
    final activas = recompensas.where((r) => r.activo).toList()
      ..sort((a, b) => a.puntosRequeridos.compareTo(b.puntosRequeridos));
    for (final r in activas) {
      DateTime? en;
      var acumulado = 0;
      for (final m in ordenados) {
        acumulado += m.puntos;
        if (acumulado >= r.puntosRequeridos) {
          en = m.fecha;
          break;
        }
      }
      if (r.puntosRequeridos <= 0) en ??= hoy;
      estadosRecompensa.add(EstadoRecompensa(recompensa: r, desbloqueadaEn: en));
    }

    // ---- Retos ----
    final diaHoy = dias[hoy];
    final semana = inicioSemana(hoy);
    final completosSemana = diasCompletos.where((d) => !d.isBefore(semana)).length;
    final puntualesSemana =
        aTiempo.where((t) => !soloFecha(t.fechaHoraProgramada).isBefore(semana)).length;
    final retos = <Reto>[
      Reto(
        titulo: 'Completa el día',
        descripcion: (diaHoy?.programadas ?? 0) == 0
            ? 'Hoy no tienes tomas programadas.'
            : 'Registra todas tus tomas de hoy.',
        periodo: PeriodoReto.diario,
        actual: diaHoy?.tomadas ?? 0,
        meta: diaHoy?.programadas ?? 0,
        puntos: ReglasPuntos.diaCompleto,
      ),
      if (comidasPrincipalesHoy != null)
        Reto(
          titulo: 'Comidas a sus horas',
          descripcion: 'Registra desayuno, comida y cena.',
          periodo: PeriodoReto.diario,
          actual: comidasPrincipalesHoy.clamp(0, 3),
          meta: 3,
          puntos: 0,
        ),
      Reto(
        titulo: 'Semana constante',
        descripcion: 'Completa ${ReglasPuntos.diasParaRetoSemanal} días esta semana.',
        periodo: PeriodoReto.semanal,
        actual: completosSemana,
        meta: ReglasPuntos.diasParaRetoSemanal,
        puntos: ReglasPuntos.retoSemanalDias,
      ),
      Reto(
        titulo: 'Semana puntual',
        descripcion: 'Confirma ${ReglasPuntos.dosisATiempoParaReto} dosis a tiempo esta semana.',
        periodo: PeriodoReto.semanal,
        actual: puntualesSemana,
        meta: ReglasPuntos.dosisATiempoParaReto,
        puntos: ReglasPuntos.retoSemanalPuntual,
      ),
    ];

    return ProgresoGamificacion(
      puntos: total,
      nivel: Nivel.de(total),
      movimientos: ordenados.reversed.toList(),
      logros: estadosLogro,
      recompensas: estadosRecompensa,
      retos: retos,
      rachaActual: racha,
      mejorRacha: mejor,
      dias: dias,
      dosisRegistradas: validas.length,
      dosisATiempo: aTiempo.length,
      mensaje: _mensaje(diaHoy, racha, validas.length, dias[sumarDias(hoy, -1)]),
    );
  }

  /// Mensajes en positivo: nunca regañan por un olvido.
  String _mensaje(DiaProgreso? hoy, int racha, int dosis, DiaProgreso? ayer) {
    if (dosis == 0) {
      return 'Cuando registres tu primera dosis empezarás a sumar puntos. ¡Tú puedes!';
    }
    if (hoy != null && hoy.completo) {
      return racha > 1
          ? '¡Día completo! Llevas $racha días seguidos cuidándote.'
          : '¡Día completo! Hoy cumpliste con todas tus tomas.';
    }
    if (racha >= 7) return '¡$racha días seguidos! Tu constancia es admirable.';
    if (racha >= 3) return 'Vas muy bien: $racha días seguidos. Sigue así.';
    if (ayer != null && ayer.omitidas > 0) {
      return 'Cada día es una nueva oportunidad. Hoy puedes empezar otra racha.';
    }
    if (hoy != null && hoy.programadas > hoy.tomadas) {
      final faltan = hoy.programadas - hoy.tomadas;
      return faltan == 1
          ? 'Te falta 1 toma para completar el día.'
          : 'Te faltan $faltan tomas para completar el día.';
    }
    return 'Cada dosis registrada es un paso más en tu cuidado.';
  }

  static String _fechaClave(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
