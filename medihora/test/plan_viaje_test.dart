import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/services/plan_viaje.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/viaje_guardado.dart';

/// Pruebas de la nueva funcionalidad de la versión 2.6: preparar viaje.
void main() {
  final ahora = DateTime(2026, 12, 10, 9, 0);
  final manana = DateTime(2026, 12, 11);

  Medicamento med(
    String id,
    String nombre, {
    int cada = 24,
    double cantidad = 1,
    double? existencias,
    bool activo = true,
    int? duracionDias,
    DateTime? alta,
  }) =>
      Medicamento(
        id: id,
        usuarioId: 'p1',
        nombre: nombre,
        dosis: Dosis(cantidad: cantidad, unidad: 'tableta'),
        horario: Horario(hora: 8, minuto: 0, intervaloHoras: cada),
        fechaAlta: alta ?? ahora,
        existencias: existencias,
        activo: activo,
        duracionDias: duracionDias,
      );

  group('Preparar viaje', () {
    test('V1 · caso esperado: cuenta tomas, reserva y existencias', () {
      final plan = PlanViaje.calcular(
        salida: manana,
        regreso: DateTime(2026, 12, 15),
        diasReserva: 2,
        ahora: ahora,
        medicamentos: [
          med('1', 'Metformina', cada: 12, existencias: 30),
          med('2', 'Losartán', cantidad: 0.5, existencias: 2),
          med('3', 'Vitamina D'),
          med('4', 'Suspendido', activo: false, existencias: 0),
        ],
      );
      expect(plan.valido, isTrue);
      expect(plan.dias, 5);
      expect(plan.items.map((i) => i.nombre).toList(), ['Losartán', 'Metformina', 'Vitamina D']);

      final metformina = plan.items[1];
      expect(metformina.tomasViaje, 10); // 2 al día × 5 días
      expect(metformina.tomasReserva, 4); // 2 al día × 2 días
      expect(metformina.cantidadTexto, '14 tableta');
      expect(metformina.estado, EstadoItemViaje.alcanza);

      final losartan = plan.items[0];
      expect(losartan.cantidad, 3.5); // 7 tomas × media tableta
      expect(losartan.faltante, 1.5);
      expect(losartan.estado, EstadoItemViaje.falta);

      expect(plan.items[2].estado, EstadoItemViaje.sinControl);
      expect(plan.porSurtir.length, 1);
      expect(plan.sinControl.length, 1);
    });

    test('V2 · errores: fechas al revés, en el pasado, muy largas y reserva inválida', () {
      List<String> errores(DateTime s, DateTime r, {int reserva = 2}) =>
          PlanViaje.validar(salida: s, regreso: r, diasReserva: reserva, ahora: ahora);

      expect(errores(DateTime(2026, 12, 15), manana), ['La fecha de regreso no puede ser antes de la salida.']);
      expect(errores(DateTime(2026, 12, 9), manana), ['La fecha de salida no puede ser antes de hoy.']);
      expect(errores(manana, DateTime(2027, 3, 11)), ['El viaje no puede durar más de 90 días.']);
      expect(errores(manana, DateTime(2026, 12, 12), reserva: 8), ['Los días de reserva deben ser de 0 a 7.']);
      expect(errores(manana, DateTime(2027, 3, 10)), isEmpty); // 90 días exactos sí se permiten

      final plan = PlanViaje.calcular(
        salida: DateTime(2026, 12, 15),
        regreso: manana,
        ahora: ahora,
        medicamentos: [med('1', 'Metformina')],
      );
      expect(plan.valido, isFalse);
      expect(plan.items, isEmpty);
    });

    test('V3 · si salgo hoy, no cuenta las tomas que ya pasaron', () {
      final plan = PlanViaje.calcular(
        salida: ahora,
        regreso: ahora,
        diasReserva: 0,
        ahora: ahora, // 9:00
        medicamentos: [med('1', 'Amoxicilina', cada: 8, alta: DateTime(2026, 12, 9, 7))],
      );
      // Hoy tocan 8:00 y 16:00; a las 9:00 solo queda la de las 16:00.
      expect(plan.items.single.tomasViaje, 1);
      expect(plan.items.single.tomasReserva, 0);
    });

    test('V4 · tratamientos que terminan antes o durante el viaje', () {
      final plan = PlanViaje.calcular(
        salida: DateTime(2026, 12, 14),
        regreso: DateTime(2026, 12, 18),
        diasReserva: 0,
        ahora: ahora,
        medicamentos: [
          med('1', 'Antibiótico corto', duracionDias: 3), // 11, 12 y 13: termina antes de salir
          med('2', 'Antibiótico largo', duracionDias: 5), // 11 al 15: dos días del viaje
        ],
      );
      expect(plan.items.map((i) => i.nombre).toList(), ['Antibiótico largo']);
      expect(plan.items.single.tomasViaje, 2);
    });

    test('V5 · sin medicamentos y texto para compartir', () {
      final vacio = PlanViaje.calcular(salida: manana, regreso: manana, ahora: ahora, medicamentos: const []);
      expect(vacio.valido, isTrue);
      expect(vacio.items, isEmpty);
      expect(vacio.textoCompartir().contains('No hay medicamentos activos'), isTrue);

      final plan = PlanViaje.calcular(
        salida: manana,
        regreso: DateTime(2026, 12, 12),
        diasReserva: 1,
        ahora: ahora,
        medicamentos: [med('1', 'Losartán', existencias: 1), med('2', 'Metformina', existencias: 10)],
      );
      final texto = plan.textoCompartir(empacados: {'2'});
      expect(texto.contains('Del 11/12/2026 al 12/12/2026 (2 días + 1 de reserva)'), isTrue);
      expect(texto.contains('[ ] Losartán: 3 tableta (faltan 2)'), isTrue);
      expect(texto.contains('[x] Metformina: 3 tableta'), isTrue);
    });

    test('V6 · lo empacado se guarda y un dato dañado no rompe la app', () {
      final viaje = ViajeGuardado(salida: manana, regreso: DateTime(2026, 12, 15), diasReserva: 3, empacados: {'1', '3'});
      final leido = ViajeGuardado.deMapa(viaje.aMapa())!;
      expect(leido.salida, viaje.salida);
      expect(leido.regreso, viaje.regreso);
      expect(leido.diasReserva, 3);
      expect(leido.empacados, {'1', '3'});

      expect(ViajeGuardado.deMapa({'salida': 'no es fecha', 'regreso': null}), isNull);
      expect(PlanViaje.numero(7.5), '7.5');
      expect(PlanViaje.numero(14), '14');
    });
  });
}
