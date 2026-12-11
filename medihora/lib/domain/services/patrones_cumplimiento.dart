import '../entities/toma.dart';
import '../value_objects/estados.dart';

/// Parte del día en la que estaba programada una toma.
enum FranjaDia {
  /// De 5:00 a 11:59.
  manana,

  /// De 12:00 a 18:59.
  tarde,

  /// De 19:00 a 4:59.
  noche,
}

/// Funciones auxiliares de [FranjaDia].
extension FranjaDiaX on FranjaDia {
  /// Texto que se muestra.
  String get etiqueta => switch (this) {
        FranjaDia.manana => 'Mañana',
        FranjaDia.tarde => 'Tarde',
        FranjaDia.noche => 'Noche',
      };

  /// Franja a la que pertenece una hora.
  static FranjaDia de(DateTime d) => d.hour >= 5 && d.hour < 12
      ? FranjaDia.manana
      : d.hour >= 12 && d.hour < 19
          ? FranjaDia.tarde
          : FranjaDia.noche;
}

/// Cuántas tomas se tomaron, se omitieron o quedaron sin registrar.
class ConteoTomas {
  /// Crea [ConteoTomas] con los datos indicados.
  const ConteoTomas({this.tomadas = 0, this.omitidas = 0, this.sinRegistrar = 0});

  /// Tomas confirmadas.
  final int tomadas;

  /// Tomas marcadas como omitidas.
  final int omitidas;

  /// Tomas cuya hora ya pasó y nadie registró.
  final int sinRegistrar;

  /// Total de tomas que ya debían ocurrir.
  int get total => tomadas + omitidas + sinRegistrar;

  /// Porcentaje de cumplimiento redondeado (null si no hay tomas).
  int? get porcentaje => total == 0 ? null : (tomadas * 100 / total).round();

  /// Suma una toma según su estado.
  ConteoTomas sumar(EstadoToma estado) => switch (estado) {
        EstadoToma.tomada => ConteoTomas(tomadas: tomadas + 1, omitidas: omitidas, sinRegistrar: sinRegistrar),
        EstadoToma.omitida => ConteoTomas(tomadas: tomadas, omitidas: omitidas + 1, sinRegistrar: sinRegistrar),
        EstadoToma.pendiente => ConteoTomas(tomadas: tomadas, omitidas: omitidas, sinRegistrar: sinRegistrar + 1),
      };
}

/// Patrones de cumplimiento de un paciente (nuevo en la versión 2.8, para
/// profesionales de salud y cuidadores).
///
/// Muestra en qué parte del día, qué día de la semana y con qué medicamento se
/// le dificulta más cumplir. Solo describe los datos: no propone cambios de
/// horario ni de dosis; esa decisión es del profesional con el paciente.
class PatronesCumplimiento {
  /// Crea [PatronesCumplimiento] con los datos indicados.
  const PatronesCumplimiento({
    required this.dias,
    required this.general,
    required this.porFranja,
    required this.porDiaSemana,
    required this.porMedicamento,
    required this.hallazgos,
  });

  /// Periodos que se pueden elegir.
  static const List<int> opcionesDias = [14, 30, 90];

  /// Tomas mínimas en un grupo para sacar una conclusión.
  static const int muestraMinima = 5;

  /// Puntos por debajo del promedio para señalar un grupo.
  static const int diferenciaMinima = 15;

  /// Nombres de los días de la semana (índice 0 = lunes).
  static const List<String> nombresDia = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

  /// Días que cubre el análisis.
  final int dias;

  /// Conteo de todo el periodo.
  final ConteoTomas general;

  /// Conteo por parte del día.
  final Map<FranjaDia, ConteoTomas> porFranja;

  /// Conteo por día de la semana (índice 0 = lunes).
  final List<ConteoTomas> porDiaSemana;

  /// Conteo por medicamento, del menor al mayor cumplimiento.
  final List<({String nombre, ConteoTomas conteo})> porMedicamento;

  /// Frases que describen lo más notable.
  final List<String> hallazgos;

  /// Analiza las tomas programadas en los últimos [dias] días hasta [ahora].
  ///
  /// Una toma pendiente cuenta como «sin registrar» solo si ya pasó más de una
  /// hora de su hora programada.
  static PatronesCumplimiento calcular({
    required List<Toma> tomas,
    required Map<String, String> nombres,
    required DateTime ahora,
    int dias = 30,
  }) {
    if (dias < 1 || dias > 365) throw ArgumentError.value(dias, 'dias', 'debe ser de 1 a 365');
    final desde = DateTime(ahora.year, ahora.month, ahora.day - dias + 1);
    final limitePendiente = ahora.subtract(const Duration(hours: 1));

    var general = const ConteoTomas();
    final franjas = {for (final f in FranjaDia.values) f: const ConteoTomas()};
    final semana = List<ConteoTomas>.filled(7, const ConteoTomas());
    final porMed = <String, ConteoTomas>{};

    for (final t in tomas) {
      final p = t.fechaHoraProgramada;
      if (p.isBefore(desde) || p.isAfter(ahora)) continue;
      if (t.estado == EstadoToma.pendiente && p.isAfter(limitePendiente)) continue;
      general = general.sumar(t.estado);
      final f = FranjaDiaX.de(p);
      franjas[f] = franjas[f]!.sumar(t.estado);
      semana[p.weekday - 1] = semana[p.weekday - 1].sumar(t.estado);
      porMed[t.medicamentoId] = (porMed[t.medicamentoId] ?? const ConteoTomas()).sumar(t.estado);
    }

    final meds = [
      for (final e in porMed.entries) (nombre: nombres[e.key] ?? 'Medicamento', conteo: e.value),
    ]..sort((a, b) {
        final pa = a.conteo.porcentaje ?? 101, pb = b.conteo.porcentaje ?? 101;
        return pa != pb ? pa.compareTo(pb) : a.nombre.compareTo(b.nombre);
      });

    return PatronesCumplimiento(
      dias: dias,
      general: general,
      porFranja: franjas,
      porDiaSemana: semana,
      porMedicamento: meds,
      hallazgos: _hallazgos(general, franjas, semana, meds),
    );
  }

  static List<String> _hallazgos(
    ConteoTomas general,
    Map<FranjaDia, ConteoTomas> franjas,
    List<ConteoTomas> semana,
    List<({String nombre, ConteoTomas conteo})> meds,
  ) {
    final base = general.porcentaje;
    if (base == null) return const ['No hay tomas registradas en este periodo.'];
    final lista = <String>['Cumplimiento general: $base % (${general.tomadas} de ${general.total} tomas).'];

    bool debil(ConteoTomas c) =>
        c.total >= muestraMinima && c.porcentaje != null && c.porcentaje! <= base - diferenciaMinima;

    final franja = FranjaDia.values.where((f) => debil(franjas[f]!)).toList()
      ..sort((a, b) => franjas[a]!.porcentaje!.compareTo(franjas[b]!.porcentaje!));
    if (franja.isNotEmpty) {
      final c = franjas[franja.first]!;
      lista.add('Las tomas de la ${franja.first.etiqueta.toLowerCase()} son las que menos se cumplen '
          '(${c.porcentaje} %, ${c.omitidas + c.sinRegistrar} sin tomar).');
    }

    final dias = [for (var i = 0; i < 7; i++) if (debil(semana[i])) i]
      ..sort((a, b) => semana[a].porcentaje!.compareTo(semana[b].porcentaje!));
    if (dias.isNotEmpty) {
      lista.add('El día con menor cumplimiento es el ${nombresDia[dias.first].toLowerCase()} '
          '(${semana[dias.first].porcentaje} %).');
    }

    if (meds.length > 1 && debil(meds.first.conteo)) {
      lista.add('El medicamento con menor cumplimiento es ${meds.first.nombre} (${meds.first.conteo.porcentaje} %).');
    }

    if (general.sinRegistrar > general.omitidas && general.sinRegistrar >= muestraMinima) {
      lista.add('La mayoría de las tomas no cumplidas quedaron sin registrar, no marcadas como omitidas.');
    }
    if (lista.length == 1 && general.total >= muestraMinima) {
      lista.add('No se ve una parte del día, día de la semana o medicamento claramente por debajo del resto.');
    }
    return lista;
  }
}
