import '../../core/fechas.dart';
import '../entities/medicamento.dart';
import '../entities/toma.dart';
import '../value_objects/estados.dart';
import 'consulta_toma.dart';
import 'interprete_voz.dart';
import 'lista_preguntas.dart';

/// Acción que la pantalla ofrece después de responder.
enum AccionAsistente {
  /// Solo se muestra y se lee la respuesta.
  ninguna,

  /// Botón «Sí, registrar» para la toma indicada (nunca se registra sola).
  confirmarToma,

  /// Botón «Llamar» al cuidador.
  llamar,

  /// Abrir la tarjeta de emergencia.
  abrirEmergencia,

  /// La pregunta ya se anotó: hay que guardar la lista nueva.
  guardarPreguntas,
}

/// Lo que responde el asistente.
class RespuestaAsistente {
  /// Crea [RespuestaAsistente] con los datos indicados.
  const RespuestaAsistente(
    this.texto, {
    this.accion = AccionAsistente.ninguna,
    this.tomaId,
    this.telefono,
    this.preguntas,
    this.medicamentoId,
  });

  /// Respuesta que se muestra y se lee en voz alta.
  final String texto;

  /// Acción que se ofrece.
  final AccionAsistente accion;

  /// Toma que se registraría con [AccionAsistente.confirmarToma].
  final String? tomaId;

  /// Teléfono para [AccionAsistente.llamar].
  final String? telefono;

  /// Lista de preguntas actualizada para [AccionAsistente.guardarPreguntas].
  final ListaPreguntas? preguntas;

  /// Medicamento del que se habla (para mostrar su foto).
  final String? medicamentoId;
}

/// Contacto al que el asistente puede llamar.
class ContactoAsistente {
  /// Crea [ContactoAsistente] con los datos indicados.
  const ContactoAsistente(this.nombre, this.telefono);

  /// Nombre del cuidador.
  final String nombre;

  /// Su teléfono.
  final String telefono;
}

/// Asistente de voz de MediHora (nuevo en la versión 2.9).
///
/// Responde con los datos que ya están en la app. Nunca registra una toma ni
/// llama por sí solo: siempre deja un botón para que la persona confirme, porque
/// el reconocimiento de voz puede equivocarse.
class AsistenteVoz {
  AsistenteVoz._();

  /// Ejemplos que se muestran y se leen como ayuda.
  static const List<String> ejemplos = [
    '¿Ya me tomé la metformina?',
    '¿Qué me toca?',
    'Ya me tomé la pastilla',
    '¿Cuántas me quedan de losartán?',
    'Anota una pregunta para el doctor: ¿puedo tomar café?',
    'Llama a mi cuidador',
  ];

  static String _hora(DateTime d) => formatoHora12(d.hour, d.minute);
  static String _num(double n) => n % 1 == 0 ? n.toInt().toString() : n.toString();
  static String _oracion(String s) => s.endsWith('.') ? s : '$s.';

  /// Responde una orden ya interpretada.
  static RespuestaAsistente responder(
    OrdenVoz orden, {
    required List<Medicamento> medicamentos,
    required List<Toma> tomas,
    required DateTime ahora,
    ContactoAsistente? contacto,
    ListaPreguntas preguntas = const ListaPreguntas(),
  }) {
    final activos = medicamentos.where((m) => m.activo).toList();
    final med = orden.medicamento;
    switch (orden.intencion) {
      case IntencionVoz.yaTome:
        if (med != null) {
          final r = ConsultaToma.responder(med, tomas, ahora);
          return RespuestaAsistente('${med.nombre}: ${r.titulo}. ${r.detalle}', medicamentoId: med.id);
        }
        final todas = ConsultaToma.responderTodos(activos, tomas, ahora);
        final sin = todas.where((r) => r.estado == EstadoConsultaToma.sinConfirmar).toList();
        if (activos.isEmpty) return const RespuestaAsistente('No tienes medicamentos activos.');
        if (sin.isEmpty) return const RespuestaAsistente('Todo lo que te tocaba hoy hasta ahora está confirmado.');
        return RespuestaAsistente(
          'Te falta confirmar: ${sin.map((r) => r.medicamento.nombre).join(', ')}. ${ConsultaToma.avisoDuda}',
        );

      case IntencionVoz.queSigue:
        final candidatos = med != null ? [med] : activos;
        DateTime? primera;
        for (final m in candidatos) {
          final s = ConsultaToma.siguienteToma(m, ahora);
          if (s != null && (primera == null || s.isBefore(primera))) primera = s;
        }
        if (primera == null) return const RespuestaAsistente('No tienes más tomas programadas.');
        final tocan = [
          for (final m in candidatos)
            if (ConsultaToma.siguienteToma(m, ahora) == primera) '${m.nombre}, ${_num(m.dosis.cantidad)} ${m.dosis.unidad}',
        ];
        return RespuestaAsistente(
          _oracion('Lo siguiente es ${tocan.join(' y ')}, ${mismoDia(primera, ahora) ? 'hoy' : 'mañana'} a las ${_hora(primera)}'),
          medicamentoId: candidatos.length == 1 ? candidatos.first.id : null,
        );

      case IntencionVoz.confirmarToma:
        final pendientes = tomas
            .where((t) =>
                t.estado == EstadoToma.pendiente &&
                mismoDia(t.fechaHoraProgramada, ahora) &&
                !t.fechaHoraProgramada.isAfter(ahora.add(const Duration(minutes: 30))) &&
                activos.any((m) => m.id == t.medicamentoId) &&
                (med == null || t.medicamentoId == med.id))
            .toList()
          ..sort((a, b) => b.fechaHoraProgramada.compareTo(a.fechaHoraProgramada));
        String nombre(Toma t) => activos.firstWhere((m) => m.id == t.medicamentoId).nombre;
        if (pendientes.isEmpty) {
          return RespuestaAsistente(med == null
              ? 'No tienes tomas pendientes por registrar en este momento.'
              : 'No tienes una toma pendiente de ${med.nombre} en este momento.');
        }
        final porMed = pendientes.map((t) => t.medicamentoId).toSet();
        if (med == null && porMed.length > 1) {
          final nombres = [for (final id in porMed) activos.firstWhere((m) => m.id == id).nombre];
          return RespuestaAsistente(
            'Tienes varias pendientes: ${nombres.join(', ')}. Dime cuál, por ejemplo: «ya me tomé la ${nombres.first.toLowerCase()}».',
          );
        }
        final t = pendientes.first;
        return RespuestaAsistente(
          '¿Registro que tomaste ${nombre(t)} de las ${_hora(t.fechaHoraProgramada)}? Toca «Sí, registrar» para confirmarlo.',
          accion: AccionAsistente.confirmarToma,
          tomaId: t.id,
          medicamentoId: t.medicamentoId,
        );

      case IntencionVoz.existencias:
        if (med == null) {
          return const RespuestaAsistente('¿De qué medicamento? Dime por ejemplo: «¿cuántas me quedan de losartán?».');
        }
        final e = med.existencias;
        if (e == null) {
          return RespuestaAsistente('No llevas control de cuántas te quedan de ${med.nombre}.', medicamentoId: med.id);
        }
        final dias = med.diasDeExistencias;
        return RespuestaAsistente(
          'Te quedan ${_num(e)} ${med.dosis.unidad} de ${med.nombre}'
          '${dias == null ? '' : ', te alcanzan para ${dias.floor()} ${dias.floor() == 1 ? 'día' : 'días'}'}.'
          '${med.pocasExistencias ? ' Conviene surtirlo pronto.' : ''}',
          medicamentoId: med.id,
        );

      case IntencionVoz.llamarCuidador:
        if (contacto == null) return const RespuestaAsistente('No tienes un cuidador con teléfono registrado.');
        return RespuestaAsistente('¿Llamo a ${contacto.nombre}? Toca «Llamar».',
            accion: AccionAsistente.llamar, telefono: contacto.telefono);

      case IntencionVoz.emergencia:
        return const RespuestaAsistente(
          'Abro tu tarjeta de emergencia. Si es grave, llama al 911.',
          accion: AccionAsistente.abrirEmergencia,
        );

      case IntencionVoz.anotarPregunta:
        if (orden.texto.isEmpty) {
          return const RespuestaAsistente(
              '¿Qué pregunta anoto? Dime por ejemplo: «anota una pregunta: ¿puedo tomar café?».');
        }
        final r = preguntas.agregar(orden.texto, ahora);
        if (r.error != null) return RespuestaAsistente(r.error!);
        return RespuestaAsistente(
          'Anoté tu pregunta: «${r.lista.pendientes.last.texto}». Tienes ${r.lista.pendientes.length} pendientes para tu médico.',
          accion: AccionAsistente.guardarPreguntas,
          preguntas: r.lista,
        );

      case IntencionVoz.ayuda:
      case IntencionVoz.desconocida:
        final inicio = orden.intencion == IntencionVoz.desconocida ? 'No te entendí. ' : '';
        return RespuestaAsistente('${inicio}Puedes decirme, por ejemplo: «${ejemplos[0]}», «${ejemplos[1]}» o «${ejemplos[2]}».');
    }
  }
}
