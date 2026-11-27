import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/services/reporte_semanal.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/resumen_agua.dart';
import 'package:medihora/domain/value_objects/resumen_diario.dart';

void main() {
  test('el reporte semanal resume medicinas y agua', () {
    final dia1 = DateTime(2026, 10, 27);
    final dia2 = DateTime(2026, 10, 28);
    final texto = construirReporteSemanal(
      nombre: 'Ana',
      dias: [
        ResumenDiario(fecha: dia1, programadas: 3, tomadas: 3, omitidas: 0),
        ResumenDiario(fecha: dia2, programadas: 3, tomadas: 2, omitidas: 1),
      ],
      agua: [
        ResumenAgua(fecha: dia1, consumidoMl: 2000, metaMl: 2000),
        ResumenAgua(fecha: dia2, consumidoMl: 1000, metaMl: 2000),
      ],
      rachaDias: 0,
    );
    expect(texto, contains('Paciente: Ana'));
    expect(texto, contains('Total: 5 de 6 tomadas (83%), 1 omitidas.'));
    expect(texto, contains('Meta cumplida 1 de 2 días. Promedio: 1500 ml al día.'));
  });

  test('la dosis se arma con cantidad y unidad por separado', () {
    final a = Dosis.desdeCampos('1/2', 'Tableta')!;
    expect(a.cantidad, 0.5);
    expect(a.unidad, 'tableta');
    expect(Dosis.desdeCampos('2,5', 'ml')!.cantidad, 2.5);
    expect(Dosis.desdeCampos('media', 'pastilla')!.cantidad, 0.5);
    expect(Dosis.desdeCampos('hola', 'ml'), isNull);
    expect(Dosis.desdeCampos('1', ''), isNull);
    expect(Dosis.desdeCampos('1 tableta', 'ml'), isNull);
  });
}
