import '../../core/fechas.dart';
import '../value_objects/dosis.dart';
import '../value_objects/estados.dart';
import '../value_objects/horario.dart';

/// Medicamento.
class Medicamento {
  /// Crea [Medicamento] con los datos indicados.
  Medicamento({
    required this.id,
    required this.usuarioId,
    required this.nombre,
    required this.dosis,
    required this.horario,
    required this.fechaAlta,
    DateTime? fechaInicio,
    this.duracionDias,
    this.indicacionAlimento,
    this.informacionAdicional,
    this.activo = true,
    this.horariosAdicionales = const <Horario>[],
    this.existencias,
    this.catalogoId,
    this.creadoPorId,
  }) : fechaInicio = fechaInicio ?? horario.proximaDesde(fechaAlta);

  /// Identificador único de [Medicamento].
  final String id;
  /// Identificador de usuario.
  final String usuarioId;
  /// Nombre que se muestra.
  final String nombre;
  /// Dosis indicada de [Medicamento].
  final Dosis dosis;

  /// Horario principal (hora de la primera toma e intervalo).
  final Horario horario;

  /// Otras horas fijas del día (por ejemplo 8:00, 14:00 y 21:00 no son un intervalo
  /// regular). Cada una se repite una vez al día.
  final List<Horario> horariosAdicionales;

  /// Cuándo se registró el medicamento.
  final DateTime fechaAlta;

  /// Primera toma programada; permite empezar mañana si la hora elegida ya pasó.
  final DateTime fechaInicio;

  /// Nulo significa tratamiento continuo, sin fecha de fin configurada.
  final int? duracionDias;
  /// Indicación alimento de [Medicamento].
  final IndicacionAlimento? indicacionAlimento;
  /// Información adicional de [Medicamento].
  final String? informacionAdicional;

  /// Un medicamento no se borra: se desactiva para conservar el historial de tomas.
  final bool activo;

  /// Unidades que quedan (opcional). Baja con cada toma confirmada.
  final double? existencias;

  /// Medicamento del catálogo del que se tomó el nombre (opcional).
  final String? catalogoId;

  /// Quién lo registró (el paciente u otra cuenta autorizada).
  final String? creadoPorId;

  /// Fin del tratamiento (null si es continuo).
  DateTime? get fechaFin =>
      duracionDias == null ? null : sumarDias(fechaInicio, duracionDias!);

  /// Horarios de [Medicamento].
  List<Horario> get horarios => [horario, ...horariosAdicionales];

  /// Cuántas tomas se hacen al día en promedio.
  double get tomasPorDia =>
      horarios.fold<double>(0, (suma, h) => suma + 24 / h.intervaloHoras);

  /// Días que alcanzan las existencias (null si no se lleva control).
  double? get diasDeExistencias {
    final e = existencias;
    if (e == null) return null;
    final porDia = dosis.cantidad * tomasPorDia;
    return porDia <= 0 ? null : e / porDia;
  }

  /// Quedan 3 días o menos: conviene reabastecer.
  bool get pocasExistencias {
    final d = diasDeExistencias;
    return d != null && d <= 3;
  }

  /// Las tomas programadas de un día, ordenadas, desde [desde] (o el inicio del
  /// tratamiento) y sin pasar del fin del tratamiento.
  List<DateTime> tomasDelDia(DateTime dia, {DateTime? desde}) {
    final minimo =
        (desde != null && desde.isAfter(fechaInicio)) ? desde : fechaInicio;
    final fin = fechaFin;
    final lista = <DateTime>[];
    final todos = horarios;
    for (var i = 0; i < todos.length; i++) {
      final h = todos[i];
      final ancla = i == 0 ? fechaInicio : h.en(fechaInicio);
      for (final t in h.tomasDelDia(dia, desde: minimo, inicio: ancla)) {
        if (fin != null && !t.isBefore(fin)) continue;
        lista.add(t);
      }
    }
    lista.sort((a, b) => a.compareTo(b));
    return lista;
  }

  /// Devuelve una copia con los campos indicados cambiados.
  Medicamento copiarCon({bool? activo, double? existencias, Dosis? dosis, Horario? horario}) {
    return Medicamento(
      id: id,
      usuarioId: usuarioId,
      nombre: nombre,
      dosis: dosis ?? this.dosis,
      horario: horario ?? this.horario,
      horariosAdicionales: horariosAdicionales,
      fechaAlta: fechaAlta,
      fechaInicio: fechaInicio,
      duracionDias: duracionDias,
      indicacionAlimento: indicacionAlimento,
      informacionAdicional: informacionAdicional,
      activo: activo ?? this.activo,
      existencias: existencias ?? this.existencias,
      catalogoId: catalogoId,
      creadoPorId: creadoPorId,
    );
  }

  /// Descripción duración de [Medicamento].
  String get descripcionDuracion =>
      duracionDias == null ? 'Tratamiento continuo' : '$duracionDias días';
}
