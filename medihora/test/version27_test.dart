import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/cita_medica.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/entities/toma.dart';
import 'package:medihora/domain/services/consulta_toma.dart';
import 'package:medihora/domain/services/detector_duplicados.dart';
import 'package:medihora/domain/services/lista_preguntas.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';

/// Pruebas de las funcionalidades nuevas de la versión 2.7:
/// «¿Ya me lo tomé?», aviso de medicamento repetido y preguntas para el médico.
void main() {
  final ahora = DateTime(2026, 12, 10, 13, 0);
  final ayer = DateTime(2026, 12, 9, 7, 0);

  Medicamento med(String id, String nombre, {int cada = 8, bool activo = true, int? duracionDias}) => Medicamento(
        id: id,
        usuarioId: 'p1',
        nombre: nombre,
        dosis: const Dosis(cantidad: 1, unidad: 'tableta'),
        horario: Horario(hora: 8, minuto: 0, intervaloHoras: cada),
        fechaAlta: ayer,
        activo: activo,
        duracionDias: duracionDias,
      );

  Toma toma(String medId, int hora, EstadoToma estado, {DateTime? confirmada}) => Toma(
        id: '$medId-$hora',
        medicamentoId: medId,
        fechaHoraProgramada: DateTime(2026, 12, 10, hora),
        estado: estado,
        fechaHoraConfirmacion: confirmada,
      );

  group('¿Ya me lo tomé?', () {
    test('Y1 · caso esperado: confirmada hoy, con hora y siguiente toma', () {
      final r = ConsultaToma.responder(
        med('1', 'Metformina'),
        [toma('1', 8, EstadoToma.tomada, confirmada: DateTime(2026, 12, 10, 8, 5)), toma('1', 16, EstadoToma.pendiente)],
        ahora,
      );
      expect(r.estado, EstadoConsultaToma.yaTomada);
      expect(r.titulo, 'Sí, ya la tomaste');
      expect(r.detalle, 'Confirmaste la de las 08:00 a.m. a las 08:05 a.m. La siguiente es hoy a las 04:00 p.m.');
      expect(r.siguiente, DateTime(2026, 12, 10, 16));
    });

    test('Y2 · caso de error: toma vencida sin confirmar muestra el aviso y va primero', () {
      final lista = ConsultaToma.responderTodos(
        [med('1', 'Atorvastatina', cada: 24), med('2', 'Losartán', cada: 24)],
        [toma('1', 8, EstadoToma.tomada), toma('2', 8, EstadoToma.pendiente)],
        ahora,
      );
      expect(lista.first.medicamento.nombre, 'Losartán');
      expect(lista.first.estado, EstadoConsultaToma.sinConfirmar);
      expect(lista.first.detalle.contains(ConsultaToma.avisoDuda), isTrue);
      expect(lista.first.siguiente, DateTime(2026, 12, 11, 8)); // mañana
    });

    test('Y3 · omitida, todavía no toca, inactivos y tratamiento terminado', () {
      final omitida = ConsultaToma.responder(med('1', 'A', cada: 24), [toma('1', 8, EstadoToma.omitida)], ahora);
      expect(omitida.estado, EstadoConsultaToma.omitida);

      final temprano = ConsultaToma.responder(med('1', 'A', cada: 24), [toma('1', 8, EstadoToma.pendiente)],
          DateTime(2026, 12, 10, 7, 30));
      expect(temprano.estado, EstadoConsultaToma.todaviaNo);
      expect(temprano.detalle, 'La siguiente es hoy a las 08:00 a.m.');

      // Empezó el 9 a las 8:00 y dura 2 días: después de la de hoy ya no hay más.
      final termina = ConsultaToma.responder(med('1', 'A', cada: 24, duracionDias: 2), const [], ahora);
      expect(termina.siguiente, isNull);
      expect(termina.detalle.contains('ya no tiene más tomas'), isTrue);

      expect(ConsultaToma.responderTodos([med('9', 'Suspendido', activo: false)], const [], ahora), isEmpty);
    });
  });

  group('Aviso de medicamento repetido', () {
    final lista = [
      med('1', 'Metformina 850 mg'),
      med('2', 'Vitamina D 1000 UI'),
      med('3', 'Paracetamol', activo: false),
    ];

    test('D1 · detecta el mismo nombre sin importar acentos, mayúsculas ni concentración', () {
      expect(DetectorDuplicados.normalizar('  METFORMINA 500mg '), 'metformina');
      expect(DetectorDuplicados.normalizar('Losartán 50 mg'), 'losartan');
      final c = DetectorDuplicados.buscar('metformina 500 MG', lista);
      expect(c.single.tipo, TipoCoincidencia.mismoNombre);
      expect(DetectorDuplicados.mensaje(c)!.contains('Ya tienes «Metformina 850 mg»'), isTrue);
      expect(DetectorDuplicados.buscar('Metformina XR', lista).single.tipo, TipoCoincidencia.parecido);
    });

    test('D2 · no avisa de más: genéricos, inactivos, el que se edita y nombres vacíos', () {
      expect(DetectorDuplicados.buscar('Vitamina B12', lista), isEmpty);
      expect(DetectorDuplicados.buscar('Paracetamol 500 mg', lista), isEmpty);
      expect(DetectorDuplicados.buscar('Metformina 850 mg', lista, excluirId: '1'), isEmpty);
      expect(DetectorDuplicados.buscar('   ', lista), isEmpty);
      expect(DetectorDuplicados.mensaje(const []), isNull);
    });
  });

  group('Preguntas para mi médico', () {
    test('P1 · agregar, responder, reabrir, eliminar y guardar', () {
      var l = const ListaPreguntas();
      l = l.agregar('¿Puedo tomarla con café?', ahora).lista;
      l = l.agregar('  ¿Hasta cuándo   sigo el tratamiento? ', ahora.add(const Duration(minutes: 1))).lista;
      expect(l.pendientes.map((p) => p.texto).toList(),
          ['¿Puedo tomarla con café?', '¿Hasta cuándo sigo el tratamiento?']);

      final id = l.pendientes.first.id;
      l = l.responder(id, 'Sí, sin problema', ahora);
      expect(l.pendientes.length, 1);
      expect(l.respondidas.single.respuesta, 'Sí, sin problema');

      final leida = ListaPreguntas.deLista(l.aLista());
      expect(leida.respondidas.single.texto, '¿Puedo tomarla con café?');

      l = l.reabrir(id);
      expect(l.pendientes.length, 2);
      l = l.eliminar(id);
      expect(l.todas.length, 1);
    });

    test('P2 · errores: vacía, muy larga, repetida y demasiadas pendientes; datos dañados', () {
      var l = const ListaPreguntas();
      expect(l.agregar('   ', ahora).error, 'Escribe tu pregunta.');
      expect(l.agregar('a' * 301, ahora).error, 'La pregunta es muy larga (máximo 300 caracteres).');
      l = l.agregar('¿Puedo hacer ejercicio?', ahora).lista;
      expect(l.agregar('¿puedo hacer EJERCICIO', ahora).error, 'Ya tienes anotada esa pregunta.');
      for (var i = 0; i < 29; i++) {
        l = l.agregar('Pregunta $i', ahora.add(Duration(seconds: i + 1))).lista;
      }
      final r = l.agregar('Una más', ahora);
      expect(r.error, 'Tienes 30 preguntas pendientes. Marca algunas como respondidas.');
      expect(r.lista.todas.length, 30);

      final danada = ListaPreguntas.deLista([
        {'id': 'x'},
        'no es mapa',
        {'id': 'ok', 'texto': 'Válida', 'creada': ahora.toIso8601String()},
      ]);
      expect(danada.todas.single.texto, 'Válida');
    });

    test('P3 · texto para compartir con la próxima cita', () {
      var l = const ListaPreguntas();
      l = l.agregar('¿Puedo tomarla con café?', ahora).lista;
      final cita = CitaMedica(
        id: 'c1',
        pacienteId: 'p1',
        fecha: DateTime(2026, 12, 15, 10, 30),
        motivo: 'Control de diabetes',
        profesional: 'Dra. López',
      );
      final texto = l.textoCompartir(cita: cita);
      expect(texto.contains('Cita: 15/12/2026 a las 10:30 a.m. · Control de diabetes con Dra. López'), isTrue);
      expect(texto.contains('1. ¿Puedo tomarla con café?'), isTrue);
      expect(const ListaPreguntas().textoCompartir().contains('No tengo preguntas pendientes.'), isTrue);
    });
  });
}
