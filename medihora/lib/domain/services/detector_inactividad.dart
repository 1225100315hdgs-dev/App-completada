import '../../core/fechas.dart';
import '../entities/toma.dart';
import '../value_objects/estados.dart';

/// Datos mínimos de un paciente para revisar su actividad.
class DatosActividad {
  /// Crea [DatosActividad] con los datos indicados.
  const DatosActividad({
    required this.pacienteId,
    required this.nombre,
    required this.tomas,
    required this.medicamentosActivos,
  });

  /// Identificador del paciente.
  final String pacienteId;

  /// Nombre del paciente.
  final String nombre;

  /// Sus tomas registradas.
  final List<Toma> tomas;

  /// Cuántos medicamentos activos tiene.
  final int medicamentosActivos;
}

/// Situación de la cuenta.
enum EstadoActividad {
  /// Registró tomas hace poco.
  activo,

  /// Lleva varios días sin registrar tomas.
  inactivo,

  /// Tiene tomas programadas desde hace días pero nunca ha registrado una.
  nuncaRegistro,

  /// No tiene medicamentos activos (no se espera que registre).
  sinTratamiento,
}

/// Resultado de un paciente.
class ActividadPaciente {
  /// Crea [ActividadPaciente] con los datos indicados.
  const ActividadPaciente({
    required this.pacienteId,
    required this.nombre,
    required this.estado,
    this.ultimoRegistro,
    this.diasSinRegistro,
  });

  /// Identificador del paciente.
  final String pacienteId;

  /// Nombre del paciente.
  final String nombre;

  /// Situación de la cuenta.
  final EstadoActividad estado;

  /// Última vez que registró una toma (tomada u omitida).
  final DateTime? ultimoRegistro;

  /// Días completos desde la última toma registrada o, si nunca registró,
  /// desde la primera toma programada.
  final int? diasSinRegistro;

  /// Hay que darle seguimiento.
  bool get requiereSeguimiento =>
      estado == EstadoActividad.inactivo || estado == EstadoActividad.nuncaRegistro;

  /// Texto corto para la lista.
  String get descripcion => switch (estado) {
        EstadoActividad.activo => 'Último registro: ${formatoFecha(ultimoRegistro!)}',
        EstadoActividad.inactivo =>
          '$diasSinRegistro días sin registrar tomas (último: ${formatoFecha(ultimoRegistro!)})',
        EstadoActividad.nuncaRegistro => 'Nunca ha registrado una toma ($diasSinRegistro días con tomas programadas)',
        EstadoActividad.sinTratamiento => 'Sin medicamentos activos',
      };
}

/// Detecta pacientes que dejaron de usar la app (nuevo en la versión 2.8, para
/// el administrador).
///
/// Solo usa fechas de registro, no qué medicamento ni qué dosis, para que el
/// administrador pueda dar seguimiento sin ver datos de salud.
class DetectorInactividad {
  DetectorInactividad._();

  /// Umbrales que se ofrecen en la pantalla.
  static const List<int> opcionesDias = [3, 7, 14, 30];

  /// Revisa a cada paciente: primero los que requieren seguimiento (más días primero).
  static List<ActividadPaciente> revisar(List<DatosActividad> pacientes, DateTime ahora, {int dias = 7}) {
    if (dias < 1) throw ArgumentError.value(dias, 'dias', 'debe ser al menos 1');
    final hoy = soloFecha(ahora);
    int diasDesde(DateTime d) => hoy.difference(soloFecha(d)).inDays;

    final lista = <ActividadPaciente>[];
    for (final p in pacientes) {
      if (p.medicamentosActivos == 0) {
        lista.add(ActividadPaciente(pacienteId: p.pacienteId, nombre: p.nombre, estado: EstadoActividad.sinTratamiento));
        continue;
      }
      DateTime? ultimo;
      DateTime? primeraProgramada;
      for (final t in p.tomas) {
        final prog = t.fechaHoraProgramada;
        if (prog.isAfter(ahora)) continue;
        if (primeraProgramada == null || prog.isBefore(primeraProgramada)) primeraProgramada = prog;
        if (t.estado == EstadoToma.pendiente) continue;
        final cuando = t.fechaHoraConfirmacion ?? prog;
        if (ultimo == null || cuando.isAfter(ultimo)) ultimo = cuando;
      }
      if (ultimo != null) {
        final d = diasDesde(ultimo);
        lista.add(ActividadPaciente(
          pacienteId: p.pacienteId,
          nombre: p.nombre,
          estado: d >= dias ? EstadoActividad.inactivo : EstadoActividad.activo,
          ultimoRegistro: ultimo,
          diasSinRegistro: d,
        ));
      } else if (primeraProgramada != null && diasDesde(primeraProgramada) >= dias) {
        lista.add(ActividadPaciente(
          pacienteId: p.pacienteId,
          nombre: p.nombre,
          estado: EstadoActividad.nuncaRegistro,
          diasSinRegistro: diasDesde(primeraProgramada),
        ));
      } else {
        // Empezó hace poco: todavía no se puede decir que esté inactivo.
        lista.add(ActividadPaciente(pacienteId: p.pacienteId, nombre: p.nombre, estado: EstadoActividad.activo));
      }
    }

    int prioridad(ActividadPaciente a) => switch (a.estado) {
          EstadoActividad.inactivo || EstadoActividad.nuncaRegistro => 0,
          EstadoActividad.activo => 1,
          EstadoActividad.sinTratamiento => 2,
        };
    lista.sort((a, b) {
      final p = prioridad(a).compareTo(prioridad(b));
      if (p != 0) return p;
      final d = (b.diasSinRegistro ?? -1).compareTo(a.diasSinRegistro ?? -1);
      return d != 0 ? d : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
    });
    return lista;
  }
}
