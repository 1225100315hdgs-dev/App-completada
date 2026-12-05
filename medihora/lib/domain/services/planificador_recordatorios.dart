import '../../core/fechas.dart';
import '../entities/medicamento.dart';
import '../entities/notificacion.dart';
import '../entities/toma.dart';
import '../value_objects/estados.dart';
import '../value_objects/preferencias_notificacion.dart';

/// Momento de un recordatorio respecto a la toma.
enum MomentoRecordatorio {
  /// Momento recordatorio: antes.
  antes,
  /// Momento recordatorio: hora.
  hora,
  /// Momento recordatorio: pendiente.
  pendiente,
  /// Momento recordatorio: segundo.
  segundo,
  /// Momento recordatorio: fin tratamiento.
  finTratamiento,
  /// Momento recordatorio: revisión.
  revision,
}

/// Una notificación que el dispositivo debe mostrar en una fecha (aunque la app esté cerrada).
class RecordatorioProgramado {
  /// Crea [RecordatorioProgramado] con los datos indicados.
  const RecordatorioProgramado({
    required this.clave,
    required this.fecha,
    required this.momento,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    this.silencioso = false,
    this.tomaId,
    this.medicamentoId,
  });

  /// Identificador único del evento: la misma clave nunca se programa dos veces.
  final String clave;
  /// Fecha del registro.
  final DateTime fecha;
  /// Momento de [RecordatorioProgramado].
  final MomentoRecordatorio momento;
  /// Título que se muestra.
  final String titulo;
  /// Mensaje que se muestra al usuario.
  final String mensaje;
  /// Tipo o categoría.
  final TipoNotificacion tipo;

  /// Llega sin sonido (horario de silencio).
  final bool silencioso;
  /// Identificador de toma.
  final String? tomaId;
  /// Identificador de medicamento.
  final String? medicamentoId;

  /// Id numérico estable para el sistema operativo (FNV-1a de 31 bits).
  int get idNumerico => idEstable(clave);

  /// Contenido del aviso al tocarlo: "tipo|referencia".
  String get payload => '${tipo.name}|${tomaId ?? medicamentoId ?? ''}';

  /// Devuelve id estable.
  static int idEstable(String texto) {
    var h = 0x811c9dc5;
    for (final c in texto.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }
}

/// Una toma futura o pendiente (existente o proyectada desde el horario).
class OcurrenciaToma {
  /// Crea [OcurrenciaToma] con los datos indicados.
  const OcurrenciaToma({
    required this.medicamentoId,
    required this.fecha,
    this.tomaId,
    this.estado = EstadoToma.pendiente,
  });

  /// Identificador de medicamento.
  final String medicamentoId;
  /// Fecha del registro.
  final DateTime fecha;
  /// Identificador de toma.
  final String? tomaId;
  /// Estado actual de [OcurrenciaToma].
  final EstadoToma estado;

  /// Clave estable para guardar este valor.
  String get clave => tomaId ?? '$medicamentoId@${fecha.toIso8601String()}';
}

/// Calcula qué recordatorios programar en el dispositivo.
///
/// Reglas:
///  - Solo avisa: nunca sugiere dosis adicionales ni cambia horarios médicos.
///  - Los textos son discretos (sin el nombre del medicamento), porque pueden verse
///    en la pantalla bloqueada.
///  - Respeta las preferencias de la persona y el horario de silencio (los recordatorios
///    de medicamentos no se omiten: llegan sin sonido si así lo eligió).
///  - Cada evento tiene una clave única; la lista no tiene repetidos.
class PlanificadorRecordatorios {
  /// Crea [PlanificadorRecordatorios] con los datos indicados.
  const PlanificadorRecordatorios();

  /// Máximo de avisos programados a la vez (iOS permite 64).
  static const int maximo = 60;
  /// Horizonte de [PlanificadorRecordatorios].
  static const Duration horizonte = Duration(hours: 48);

  /// Título que se muestra.
  static const String titulo = 'MediHora';

  /// Devuelve mensaje que corresponde al valor indicado.
  static String mensajeDe(MomentoRecordatorio m, {int minutos = 0}) {
    switch (m) {
      case MomentoRecordatorio.antes:
        return 'Tu próxima toma es en $minutos minutos.';
      case MomentoRecordatorio.hora:
        return 'Es hora de tu medicamento. Ábrelo para registrarlo.';
      case MomentoRecordatorio.pendiente:
        return 'Tienes una dosis pendiente de registrar.';
      case MomentoRecordatorio.segundo:
        return 'Segundo recordatorio: tu dosis sigue sin registrarse.';
      case MomentoRecordatorio.finTratamiento:
        return 'Un tratamiento está por terminar. Revisa las indicaciones con tu profesional de salud.';
      case MomentoRecordatorio.revision:
        return 'Es buen momento para revisar tu tratamiento con tu profesional de salud.';
    }
  }

  /// Tomas existentes pendientes y las proyectadas de las próximas [horizonte] horas.
  List<OcurrenciaToma> ocurrencias({
    required List<Medicamento> medicamentos,
    required List<Toma> tomas,
    required DateTime ahora,
    required List<DateTime> Function(Medicamento m) proximas,
  }) {
    final lista = <OcurrenciaToma>[];
    final limite = ahora.add(horizonte);
    final existentes = <String>{};
    for (final t in tomas) {
      existentes.add('${t.medicamentoId}@${t.fechaHoraProgramada.millisecondsSinceEpoch}');
      if (t.estado != EstadoToma.pendiente) continue;
      if (t.fechaHoraProgramada.isAfter(limite)) continue;
      // Tomas pendientes de hasta 3 horas atrás todavía pueden recibir avisos de seguimiento.
      if (ahora.difference(t.fechaHoraProgramada) > const Duration(hours: 3)) continue;
      lista.add(OcurrenciaToma(medicamentoId: t.medicamentoId, fecha: t.fechaHoraProgramada, tomaId: t.id));
    }
    for (final m in medicamentos.where((m) => m.activo)) {
      for (final f in proximas(m)) {
        if (f.isAfter(limite)) break;
        if (existentes.contains('${m.id}@${f.millisecondsSinceEpoch}')) continue;
        lista.add(OcurrenciaToma(medicamentoId: m.id, fecha: f));
      }
    }
    lista.sort((a, b) => a.fecha.compareTo(b.fecha));
    return lista;
  }

  /// Planifica (operación de [PlanificadorRecordatorios]).
  List<RecordatorioProgramado> planificar({
    required List<OcurrenciaToma> ocurrencias,
    required PreferenciasNotificacion preferencias,
    required DateTime ahora,
    List<Medicamento> medicamentos = const [],
  }) {
    final p = preferencias;
    if (!p.activas || !p.push) return const [];
    final plan = <String, RecordatorioProgramado>{};

    void agregar(OcurrenciaToma o, MomentoRecordatorio m, DateTime fecha, TipoNotificacion tipo) {
      if (!fecha.isAfter(ahora)) return;
      if (!p.permite(tipo)) return;
      final clave = 'toma:${o.clave}:${m.name}';
      plan.putIfAbsent(
        clave,
        () => RecordatorioProgramado(
          clave: clave,
          fecha: fecha,
          momento: m,
          titulo: titulo,
          mensaje: mensajeDe(m, minutos: p.minutosAntes),
          tipo: tipo,
          silencioso: p.silenciarMedicamentos && p.enSilencio(fecha),
          tomaId: o.tomaId,
          medicamentoId: o.medicamentoId,
        ),
      );
    }

    if (p.recordatorios) {
      for (final o in ocurrencias.where((o) => o.estado == EstadoToma.pendiente)) {
        if (p.minutosAntes > 0) {
          agregar(o, MomentoRecordatorio.antes, o.fecha.subtract(Duration(minutes: p.minutosAntes)),
              TipoNotificacion.recordatorio);
        }
        if (p.alHorario) {
          agregar(o, MomentoRecordatorio.hora, o.fecha, TipoNotificacion.recordatorio);
        }
        if (p.pendientes) {
          agregar(o, MomentoRecordatorio.pendiente, o.fecha.add(Duration(minutes: p.minutosPendiente)),
              TipoNotificacion.dosisPendiente);
          if (p.segundoRecordatorio && p.minutosSegundo > p.minutosPendiente) {
            agregar(o, MomentoRecordatorio.segundo, o.fecha.add(Duration(minutes: p.minutosSegundo)),
                TipoNotificacion.dosisPendiente);
          }
        }
      }
    }

    if (p.finTratamiento && p.permite(TipoNotificacion.tratamiento)) {
      for (final m in medicamentos.where((m) => m.activo)) {
        final fin = m.fechaFin;
        DateTime? fecha;
        MomentoRecordatorio? momento;
        if (fin != null) {
          // Dos días antes del fin, a las 9:00.
          final aviso = sumarDias(soloFecha(fin), -2).add(const Duration(hours: 9));
          if (aviso.isAfter(ahora) && aviso.isBefore(ahora.add(horizonte))) {
            fecha = aviso;
            momento = MomentoRecordatorio.finTratamiento;
          }
        } else {
          // Tratamiento continuo: una revisión cada 30 días desde su inicio, a las 10:00.
          final dias = soloFecha(ahora).difference(soloFecha(m.fechaInicio)).inDays;
          if (dias >= 0) {
            final siguiente = sumarDias(soloFecha(m.fechaInicio), ((dias ~/ 30) + 1) * 30)
                .add(const Duration(hours: 10));
            if (siguiente.isBefore(ahora.add(horizonte))) {
              fecha = siguiente;
              momento = MomentoRecordatorio.revision;
            }
          }
        }
        if (fecha == null || momento == null) continue;
        final efectiva = p.enSilencio(fecha) ? p.finDelSilencio(fecha) : fecha;
        final clave = 'tratamiento:${m.id}:${momento.name}:${soloFecha(fecha).toIso8601String()}';
        plan.putIfAbsent(
          clave,
          () => RecordatorioProgramado(
            clave: clave,
            fecha: efectiva,
            momento: momento!,
            titulo: titulo,
            mensaje: mensajeDe(momento),
            tipo: TipoNotificacion.tratamiento,
            medicamentoId: m.id,
          ),
        );
      }
    }

    final lista = plan.values.toList()..sort((a, b) => a.fecha.compareTo(b.fecha));
    return lista.length > maximo ? lista.sublist(0, maximo) : lista;
  }
}
