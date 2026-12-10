import '../../core/fechas.dart';
import '../entities/medicamento.dart';
import '../entities/toma.dart';
import '../value_objects/estados.dart';

/// Respuesta corta a «¿ya me lo tomé?» para un medicamento.
enum EstadoConsultaToma {
  /// Ya pasó la hora de una toma de hoy y no se ha confirmado.
  sinConfirmar,

  /// La última toma de hoy que ya pasó está confirmada como tomada.
  yaTomada,

  /// La última toma de hoy que ya pasó se marcó como omitida.
  omitida,

  /// Hoy todavía no llega la hora de ninguna toma.
  todaviaNo,
}

/// Lo que se le muestra al paciente sobre un medicamento.
class RespuestaToma {
  /// Crea [RespuestaToma] con los datos indicados.
  const RespuestaToma({
    required this.medicamento,
    required this.estado,
    required this.titulo,
    required this.detalle,
    this.siguiente,
  });

  /// Medicamento al que se refiere.
  final Medicamento medicamento;

  /// Resumen del estado.
  final EstadoConsultaToma estado;

  /// Respuesta en letra grande: «Sí, ya la tomaste».
  final String titulo;

  /// Explicación con horas.
  final String detalle;

  /// Próxima toma programada (null si el tratamiento ya terminó).
  final DateTime? siguiente;
}

/// Responde «¿ya me lo tomé?» con las tomas registradas (nueva en la versión 2.7).
///
/// Solo lee lo que el paciente confirmó en la app. No sugiere tomar ni repetir
/// dosis: si hay una toma sin confirmar, invita a revisar antes de tomar otra.
class ConsultaToma {
  ConsultaToma._();

  /// Aviso que acompaña a una toma sin confirmar.
  static const String avisoDuda =
      'Si no recuerdas si la tomaste, pregunta a tu médico o farmacéutico antes de tomar otra.';

  static String _hora(DateTime d) => formatoHora12(d.hour, d.minute);

  /// Cierra la oración sin duplicar el punto de «a.m.» o «p.m.».
  static String _oracion(String s) => s.endsWith('.') ? s : '$s.';

  /// Próxima toma programada después de [ahora] (hoy o mañana).
  static DateTime? siguienteToma(Medicamento m, DateTime ahora) {
    final hoy = m.tomasDelDia(ahora, desde: ahora).where((t) => t.isAfter(ahora));
    if (hoy.isNotEmpty) return hoy.first;
    final manana = m.tomasDelDia(sumarDias(soloFecha(ahora), 1));
    return manana.isEmpty ? null : manana.first;
  }

  /// Respuesta para un medicamento con sus [tomas] (de cualquier fecha).
  static RespuestaToma responder(Medicamento m, List<Toma> tomas, DateTime ahora) {
    final siguiente = siguienteToma(m, ahora);
    final textoSiguiente = siguiente == null
        ? 'Tu tratamiento ya no tiene más tomas programadas.'
        : _oracion('La siguiente es ${mismoDia(siguiente, ahora) ? 'hoy' : 'mañana'} a las ${_hora(siguiente)}');

    final pasadasHoy = tomas
        .where((t) =>
            t.medicamentoId == m.id &&
            mismoDia(t.fechaHoraProgramada, ahora) &&
            !t.fechaHoraProgramada.isAfter(ahora))
        .toList()
      ..sort((a, b) => a.fechaHoraProgramada.compareTo(b.fechaHoraProgramada));

    final sinConfirmar = pasadasHoy.where((t) => t.estado == EstadoToma.pendiente).toList();
    if (sinConfirmar.isNotEmpty) {
      final horas = sinConfirmar.map((t) => _hora(t.fechaHoraProgramada)).join(', ');
      return RespuestaToma(
        medicamento: m,
        estado: EstadoConsultaToma.sinConfirmar,
        titulo: 'No la has confirmado',
        detalle: '${sinConfirmar.length == 1 ? 'La toma' : 'Las tomas'} de las $horas '
            '${sinConfirmar.length == 1 ? 'sigue' : 'siguen'} sin confirmar. $avisoDuda',
        siguiente: siguiente,
      );
    }

    if (pasadasHoy.isNotEmpty) {
      final ultima = pasadasHoy.last;
      if (ultima.estado == EstadoToma.tomada) {
        final conf = ultima.fechaHoraConfirmacion;
        return RespuestaToma(
          medicamento: m,
          estado: EstadoConsultaToma.yaTomada,
          titulo: 'Sí, ya la tomaste',
          detalle: '${_oracion('Confirmaste la de las ${_hora(ultima.fechaHoraProgramada)}'
              '${conf == null ? '' : ' a las ${_hora(conf)}'}')} $textoSiguiente',
          siguiente: siguiente,
        );
      }
      return RespuestaToma(
        medicamento: m,
        estado: EstadoConsultaToma.omitida,
        titulo: 'La marcaste como omitida',
        detalle: 'La de las ${_hora(ultima.fechaHoraProgramada)} quedó como omitida. $textoSiguiente',
        siguiente: siguiente,
      );
    }

    return RespuestaToma(
      medicamento: m,
      estado: EstadoConsultaToma.todaviaNo,
      titulo: 'Todavía no te toca',
      detalle: textoSiguiente,
      siguiente: siguiente,
    );
  }

  /// Respuestas de todos los medicamentos activos: primero las que faltan por
  /// confirmar y luego por nombre.
  static List<RespuestaToma> responderTodos(List<Medicamento> medicamentos, List<Toma> tomas, DateTime ahora) {
    final lista = [
      for (final m in medicamentos.where((m) => m.activo)) responder(m, tomas, ahora),
    ];
    lista.sort((a, b) {
      final pa = a.estado == EstadoConsultaToma.sinConfirmar ? 0 : 1;
      final pb = b.estado == EstadoConsultaToma.sinConfirmar ? 0 : 1;
      if (pa != pb) return pa - pb;
      return a.medicamento.nombre.toLowerCase().compareTo(b.medicamento.nombre.toLowerCase());
    });
    return lista;
  }
}
