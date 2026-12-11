import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/entities/toma.dart';
import 'package:medihora/domain/services/asistente_voz.dart';
import 'package:medihora/domain/services/interprete_voz.dart';
import 'package:medihora/domain/services/lista_preguntas.dart';
import 'package:medihora/domain/services/pastillero.dart';
import 'package:medihora/domain/services/patrones_cumplimiento.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';

/// Pruebas de la versión 2.9: asistente de voz y pastillero semanal.
void main() {
  final ahora = DateTime(2026, 12, 11, 9, 0);

  Medicamento med(String id, String nombre,
          {int hora = 8, int cada = 12, double cantidad = 1, String unidad = 'tableta', double? existencias}) =>
      Medicamento(
        id: id,
        usuarioId: 'p',
        nombre: nombre,
        dosis: Dosis(cantidad: cantidad, unidad: unidad),
        horario: Horario(hora: hora, minuto: 0, intervaloHoras: cada),
        fechaAlta: DateTime(2026, 12, 1),
        existencias: existencias,
      );

  final metformina = med('1', 'Metformina 850 mg', existencias: 4);
  final losartan = med('2', 'Losartán 50 mg', hora: 9, cada: 24);
  final jarabe = med('3', 'Ambroxol jarabe', hora: 20, cada: 24, cantidad: 5, unidad: 'ml');
  final meds = [metformina, losartan, jarabe];

  Toma toma(String medId, int hora, EstadoToma estado) => Toma(
        id: 't$medId-$hora',
        medicamentoId: medId,
        fechaHoraProgramada: DateTime(2026, 12, 11, hora),
        estado: estado,
      );

  IntencionVoz intencion(String frase) => InterpreteVoz.interpretar(frase, meds).intencion;

  group('Asistente de voz · intérprete', () {
    test('V1 · entiende frases naturales, con o sin signos', () {
      expect(intencion('¿Ya me tomé la metformina?'), IntencionVoz.yaTome);
      expect(intencion('no me acuerdo si ya me la tomé'), IntencionVoz.yaTome);
      expect(intencion('ya me tomé la metformina'), IntencionVoz.confirmarToma);
      expect(intencion('registra el losartán'), IntencionVoz.confirmarToma);
      expect(intencion('qué me toca'), IntencionVoz.queSigue);
      expect(intencion('A QUÉ HORA ME TOCA la siguiente'), IntencionVoz.queSigue);
      expect(intencion('cuántas pastillas me quedan de losartán'), IntencionVoz.existencias);
      expect(intencion('llama a mi hija'), IntencionVoz.llamarCuidador);
      expect(intencion('auxilio me siento mal'), IntencionVoz.emergencia);
      expect(intencion('qué puedo decir'), IntencionVoz.ayuda);
      expect(intencion('pon música'), IntencionVoz.desconocida);
      expect(intencion('   '), IntencionVoz.desconocida);
    });

    test('V2 · reconoce el medicamento aunque el reconocimiento se equivoque un poco', () {
      expect(InterpreteVoz.buscarMedicamento('ya me tomé la metformin', meds)?.id, '1');
      expect(InterpreteVoz.buscarMedicamento('el LOSARTAN', meds)?.id, '2');
      expect(InterpreteVoz.buscarMedicamento('la aspirina', meds), isNull);
      expect(InterpreteVoz.distancia('kitten', 'sitting'), 3);

      final o = InterpreteVoz.interpretar('Anota una pregunta para el doctor: ¿Puedo tomar café?', meds);
      expect(o.intencion, IntencionVoz.anotarPregunta);
      expect(o.texto, '¿Puedo tomar café?');
    });
  });

  group('Asistente de voz · respuestas', () {
    RespuestaAsistente responder(String frase, List<Toma> tomas, {ListaPreguntas? preguntas, ContactoAsistente? contacto}) =>
        AsistenteVoz.responder(
          InterpreteVoz.interpretar(frase, meds),
          medicamentos: meds,
          tomas: tomas,
          ahora: ahora,
          contacto: contacto,
          preguntas: preguntas ?? const ListaPreguntas(),
        );

    test('V3 · caso esperado: confirmar pide botón, nunca registra solo', () {
      final r = responder('ya me tomé la metformina', [toma('1', 8, EstadoToma.pendiente)]);
      expect(r.accion, AccionAsistente.confirmarToma);
      expect(r.tomaId, 't1-8');
      expect(r.texto, '¿Registro que tomaste Metformina 850 mg de las 08:00 a.m.? Toca «Sí, registrar» para confirmarlo.');

      final s = responder('qué me toca', const []);
      expect(s.texto, 'Lo siguiente es Metformina 850 mg, 1 tableta y Ambroxol jarabe, 5 ml, hoy a las 08:00 p.m.');

      final e = responder('cuántas me quedan de metformina', const []);
      expect(e.texto, 'Te quedan 4 tableta de Metformina 850 mg, te alcanzan para 2 días. Conviene surtirlo pronto.');
    });

    test('V4 · casos de error: varias pendientes, nada pendiente, sin contacto y no entendido', () {
      final varias = responder('ya me la tomé', [toma('1', 8, EstadoToma.pendiente), toma('2', 9, EstadoToma.pendiente)]);
      expect(varias.accion, AccionAsistente.ninguna);
      expect(varias.texto.startsWith('Tienes varias pendientes'), isTrue);

      expect(responder('ya me tomé el losartán', const []).texto,
          'No tienes una toma pendiente de Losartán 50 mg en este momento.');
      expect(responder('llama a mi hija', const []).texto, 'No tienes un cuidador con teléfono registrado.');
      expect(responder('pon música', const []).texto.startsWith('No te entendí.'), isTrue);
      expect(responder('cuántas me quedan', const []).texto.startsWith('¿De qué medicamento?'), isTrue);

      final llamar = responder('llama a mi hija', const [], contacto: const ContactoAsistente('Ana', '4181234567'));
      expect(llamar.accion, AccionAsistente.llamar);
      expect(llamar.telefono, '4181234567');
    });

    test('V5 · anota preguntas por voz y avisa si falta confirmar', () {
      final r = responder('anota una pregunta: puedo tomar café', const []);
      expect(r.accion, AccionAsistente.guardarPreguntas);
      expect(r.preguntas!.pendientes.single.texto, 'puedo tomar café');

      final y = responder('ya me tomé o no', [toma('1', 8, EstadoToma.pendiente), toma('2', 9, EstadoToma.tomada)]);
      expect(y.texto.startsWith('Te falta confirmar: Metformina 850 mg.'), isTrue);
    });
  });

  group('Pastillero semanal', () {
    test('S1 · caso esperado: reparte por día y parte del día, y suma la semana', () {
      final p = Pastillero.armar([...meds, med('4', 'Aspirina', hora: 14, cada: 24, cantidad: 0.5)], ahora);
      expect(p.compartimentos.length, 21);
      final lunes = p.delDia(DateTime(2026, 12, 14));
      expect(lunes.map((c) => c.pastillas.map((x) => x.nombre).join('+')).toList(),
          ['Losartán 50 mg+Metformina 850 mg', 'Aspirina', 'Metformina 850 mg']);
      expect(lunes[1].pastillas.single.cantidadTexto, '½ tableta');
      expect(lunes[0].clave, '2026-12-14|manana');
      expect(p.fueraDelPastillero, ['Ambroxol jarabe']);

      final total = p.totales.firstWhere((t) => t.nombre.startsWith('Metformina'));
      expect(total.cantidad, 14);
      expect(total.noAlcanza, isTrue); // solo hay 4
    });

    test('S2 · reglas: fracciones, unidades que no caben, varias tomas en la misma franja y límites', () {
      expect(Pastillero.fraccion(1.5), '1½');
      expect(Pastillero.fraccion(0.25), '¼');
      expect(Pastillero.fraccion(2), '2');
      expect(Pastillero.esNoSolido('gotas'), isTrue);
      expect(Pastillero.esNoSolido('cápsula'), isFalse);

      final cada4 = Pastillero.armar([med('9', 'Amoxicilina', hora: 6, cada: 4)], ahora, dias: 1);
      final manana = cada4.compartimentos.firstWhere((c) => c.franja == FranjaDia.manana);
      expect(manana.pastillas.single.cantidad, 2); // 6:00 y 10:00
      expect(manana.pastillas.single.horas.length, 2);

      expect(Pastillero.armar(const [], ahora).conPastillas, isEmpty);
      expect(() => Pastillero.armar(meds, ahora, dias: 15), throwsArgumentError);
    });
  });
}
