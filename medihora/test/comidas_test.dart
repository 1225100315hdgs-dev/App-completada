import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/mappers.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/entities/registro_comida.dart';
import 'package:medihora/domain/services/reporte_semanal.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/resumen_agua.dart';
import 'package:medihora/domain/value_objects/resumen_comidas.dart';
import 'package:medihora/domain/value_objects/resumen_diario.dart';

void main() {
  test('el resumen de comidas cuenta solo las principales y dice cuáles faltan', () {
    final r = ResumenComidas(
      fecha: DateTime(2026, 10, 28),
      tipos: [TipoComida.desayuno, TipoComida.colacion, TipoComida.colacion],
    );
    expect(r.registros, 3);
    expect(r.principales, 1);
    expect(r.completo, isFalse);
    expect(r.faltantes, [TipoComida.comida, TipoComida.cena]);

    final completo = ResumenComidas(
      fecha: DateTime(2026, 10, 28),
      tipos: [TipoComida.desayuno, TipoComida.comida, TipoComida.cena],
    );
    expect(completo.completo, isTrue);
    expect(completo.faltantes, isEmpty);
  });

  test('el tipo de comida se sugiere según la hora', () {
    expect(TipoComidaX.sugeridoPara(DateTime(2026, 10, 28, 8)), TipoComida.desayuno);
    expect(TipoComidaX.sugeridoPara(DateTime(2026, 10, 28, 14)), TipoComida.comida);
    expect(TipoComidaX.sugeridoPara(DateTime(2026, 10, 28, 20)), TipoComida.cena);
  });

  test('las comidas se guardan y se leen como JSON', () async {
    final repo = MemoriaMediHoraRepository();
    await repo.guardarComida(
      RegistroComida(
        id: 'c1',
        usuarioId: 'u1',
        fechaHora: DateTime(2026, 10, 28, 8, 30),
        tipo: TipoComida.desayuno,
        descripcion: 'Avena con fruta',
      ),
    );
    final copia = MemoriaMediHoraRepository()..cargarDesdeJson(repo.aJson());
    final leida = copia.comidasDe('u1').single;
    expect(leida.tipo, TipoComida.desayuno);
    expect(leida.descripcion, 'Avena con fruta');
    expect(comidaDeMapa(comidaAMapa(leida)).fechaHora, leida.fechaHora);

    await copia.eliminarComida('c1');
    expect(copia.comidasDe('u1'), isEmpty);
  });

  test('el reporte semanal incluye la sección de comidas', () {
    final dia = DateTime(2026, 10, 28);
    final texto = construirReporteSemanal(
      nombre: 'Ana',
      dias: [ResumenDiario(fecha: dia, programadas: 1, tomadas: 1, omitidas: 0)],
      agua: [ResumenAgua(fecha: dia, consumidoMl: 2000, metaMl: 2000)],
      comidas: [
        ResumenComidas(
          fecha: dia,
          tipos: [TipoComida.desayuno, TipoComida.comida, TipoComida.cena],
        ),
      ],
      rachaDias: 1,
    );
    expect(texto, contains('COMIDAS'));
    expect(texto, contains('3 de 3 comidas principales'));
    expect(texto, contains('Comidas principales completas 1 de 1 días.'));
  });
}
