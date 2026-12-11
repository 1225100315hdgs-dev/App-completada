import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/entities/toma.dart';
import 'package:medihora/domain/services/detector_inactividad.dart';
import 'package:medihora/domain/services/lista_surtido.dart';
import 'package:medihora/domain/services/patrones_cumplimiento.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';

/// Pruebas de las funcionalidades de la versión 2.8 para los demás roles:
/// lista de surtido (cuidador), patrones de cumplimiento (profesional y
/// cuidador) y cuentas sin actividad (administrador).
void main() {
  final ahora = DateTime(2026, 12, 11, 15, 0); // viernes

  Medicamento med(String id, String nombre, {double? existencias, int cada = 12, bool activo = true}) => Medicamento(
        id: id,
        usuarioId: 'p',
        nombre: nombre,
        dosis: const Dosis(cantidad: 1, unidad: 'tableta'),
        horario: Horario(hora: 8, minuto: 0, intervaloHoras: cada),
        fechaAlta: DateTime(2026, 12, 1),
        existencias: existencias,
        activo: activo,
      );

  Toma toma(String med, DateTime cuando, EstadoToma estado, {DateTime? confirmada}) => Toma(
        id: '$med-${cuando.millisecondsSinceEpoch}',
        medicamentoId: med,
        fechaHoraProgramada: cuando,
        estado: estado,
        fechaHoraConfirmacion: confirmada,
      );

  group('Cuidador · lista de surtido', () {
    final pacientes = [
      MedicamentosDePaciente(pacienteId: 'a', nombre: 'María', medicamentos: [
        med('1', 'Metformina', existencias: 4), // 2 al día → 2 días
        med('2', 'Losartán', existencias: 30, cada: 24), // 30 días
        med('3', 'Vitamina D'), // sin control
      ]),
      MedicamentosDePaciente(pacienteId: 'b', nombre: 'José', medicamentos: [
        med('4', 'Omeprazol', existencias: 0, cada: 24), // agotado
        med('5', 'Atorvastatina', existencias: 10, cada: 24), // 10 días
        med('6', 'Suspendido', existencias: 1, activo: false),
      ]),
    ];

    test('S1 · caso esperado: junta a todos los pacientes y ordena por urgencia', () {
      final l = ListaSurtido.generar(pacientes, diasLimite: 14);
      expect(l.items.map((i) => i.medicamento).toList(), ['Omeprazol', 'Metformina', 'Atorvastatina']);
      expect(l.items[0].agotado, isTrue);
      expect(l.items[0].descripcion, 'se acabó');
      expect(l.items[1].descripcion, 'quedan 4 tableta (2 días)');
      expect(l.urgentes, 2);
      expect(l.sinControl, ['María · Vitamina D']);
      final texto = l.textoCompartir();
      expect(texto.contains('José:\n[ ] Omeprazol — se acabó'), isTrue);
      expect(texto.contains('María:\n[ ] Metformina — quedan 4 tableta (2 días)'), isTrue);
    });

    test('S2 · límites: 3 días, sin pacientes y valor inválido', () {
      expect(ListaSurtido.generar(pacientes, diasLimite: 3).items.length, 2);
      final vacia = ListaSurtido.generar(const []);
      expect(vacia.items, isEmpty);
      expect(vacia.textoCompartir().contains('No hay medicamentos por surtir.'), isTrue);
      expect(() => ListaSurtido.generar(pacientes, diasLimite: 0), throwsArgumentError);
    });
  });

  group('Profesional · patrones de cumplimiento', () {
    // 10 días (2 al 11 de diciembre): la de las 8:00 siempre se toma; la de las 21:00 se olvida a menudo.
    List<Toma> historial() {
      final lista = <Toma>[];
      for (var d = 1; d <= 10; d++) {
        final dia = DateTime(2026, 12, d);
        if (d > 1) lista.add(toma('m1', DateTime(dia.year, dia.month, dia.day, 8), EstadoToma.tomada));
        final noche = DateTime(dia.year, dia.month, dia.day, 21);
        lista.add(toma('m2', noche, d.isEven ? EstadoToma.tomada : (d % 3 == 0 ? EstadoToma.omitida : EstadoToma.pendiente)));
      }
      return lista;
    }

    test('P1 · caso esperado: encuentra la franja y el medicamento con menor cumplimiento', () {
      final p = PatronesCumplimiento.calcular(
        tomas: historial(),
        nombres: {'m1': 'Metformina', 'm2': 'Atorvastatina'},
        ahora: ahora,
        dias: 14,
      );
      expect(p.general.total, 19);
      expect(p.porFranja[FranjaDia.manana]!.porcentaje, 100);
      expect(p.porFranja[FranjaDia.noche]!.porcentaje, 50);
      expect(p.porMedicamento.first.nombre, 'Atorvastatina');
      expect(p.hallazgos.first, 'Cumplimiento general: 74 % (14 de 19 tomas).');
      expect(p.hallazgos.any((h) => h.startsWith('Las tomas de la noche son las que menos se cumplen (50 %')), isTrue);
      expect(p.hallazgos.any((h) => h.contains('Atorvastatina (50 %)')), isTrue);
    });

    test('P2 · reglas: periodo, tomas futuras, pendientes recientes y sin datos', () {
      final reciente = toma('m1', ahora.subtract(const Duration(minutes: 30)), EstadoToma.pendiente);
      final futura = toma('m1', ahora.add(const Duration(hours: 2)), EstadoToma.pendiente);
      final vieja = toma('m1', DateTime(2026, 10, 1, 8), EstadoToma.omitida);
      final p = PatronesCumplimiento.calcular(tomas: [reciente, futura, vieja], nombres: const {}, ahora: ahora);
      expect(p.general.total, 0);
      expect(p.hallazgos, ['No hay tomas registradas en este periodo.']);
      expect(FranjaDiaX.de(DateTime(2026, 1, 1, 4, 59)), FranjaDia.noche);
      expect(FranjaDiaX.de(DateTime(2026, 1, 1, 12)), FranjaDia.tarde);
      expect(() => PatronesCumplimiento.calcular(tomas: const [], nombres: const {}, ahora: ahora, dias: 0),
          throwsArgumentError);
    });
  });

  group('Administrador · cuentas sin actividad', () {
    test('A1 · clasifica activos, inactivos, nunca registró y sin tratamiento', () {
      final r = DetectorInactividad.revisar([
        DatosActividad(pacienteId: '1', nombre: 'Ana', medicamentosActivos: 2, tomas: [
          toma('x', DateTime(2026, 12, 10, 8), EstadoToma.tomada, confirmada: DateTime(2026, 12, 10, 8, 10)),
        ]),
        DatosActividad(pacienteId: '2', nombre: 'Beto', medicamentosActivos: 1, tomas: [
          toma('x', DateTime(2026, 12, 1, 8), EstadoToma.tomada, confirmada: DateTime(2026, 12, 1, 8, 5)),
          toma('x', DateTime(2026, 12, 9, 8), EstadoToma.pendiente),
        ]),
        DatosActividad(pacienteId: '3', nombre: 'Carla', medicamentosActivos: 1, tomas: [
          toma('x', DateTime(2026, 11, 20, 8), EstadoToma.pendiente),
        ]),
        const DatosActividad(pacienteId: '4', nombre: 'Daniel', medicamentosActivos: 0, tomas: []),
      ], ahora);
      expect(r.map((a) => a.nombre).toList(), ['Carla', 'Beto', 'Ana', 'Daniel']);
      expect(r[0].estado, EstadoActividad.nuncaRegistro);
      expect(r[0].descripcion, 'Nunca ha registrado una toma (21 días con tomas programadas)');
      expect(r[1].estado, EstadoActividad.inactivo);
      expect(r[1].descripcion, '10 días sin registrar tomas (último: 01/12/2026)');
      expect(r[2].estado, EstadoActividad.activo);
      expect(r[3].estado, EstadoActividad.sinTratamiento);
      expect(r.where((a) => a.requiereSeguimiento).length, 2);
    });

    test('A2 · el umbral cambia el resultado; cuentas nuevas y valor inválido', () {
      final datos = [
        DatosActividad(pacienteId: '2', nombre: 'Beto', medicamentosActivos: 1, tomas: [
          toma('x', DateTime(2026, 12, 1, 8), EstadoToma.omitida),
        ]),
        DatosActividad(pacienteId: '5', nombre: 'Nueva', medicamentosActivos: 1, tomas: [
          toma('x', DateTime(2026, 12, 10, 8), EstadoToma.pendiente),
        ]),
      ];
      expect(DetectorInactividad.revisar(datos, ahora, dias: 14).every((a) => a.estado == EstadoActividad.activo), isTrue);
      expect(DetectorInactividad.revisar(datos, ahora, dias: 7).first.estado, EstadoActividad.inactivo);
      expect(() => DetectorInactividad.revisar(datos, ahora, dias: 0), throwsArgumentError);
    });
  });
}
