import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/mappers.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/entities/alerta_cuidador.dart';
import 'package:medihora/domain/entities/cuidador.dart';
import 'package:medihora/domain/value_objects/contacto.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/parentesco.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/racha.dart';
import 'package:medihora/domain/value_objects/resumen_diario.dart';

void main() {
  test('un medicamento guardado con dosis en texto antiguo se sigue leyendo', () {
    final mapa = medicamentoAMapa(
      Medicamento(
        id: 'm1',
        usuarioId: 'u1',
        nombre: 'Losartán',
        dosis: const Dosis(cantidad: 1, unidad: 'tableta'),
        horario: const Horario(hora: 8, minuto: 0),
        fechaAlta: DateTime(2026, 10, 20, 7),
      ),
    )
      ..remove('dosisCantidad')
      ..remove('dosisUnidad')
      ..['dosis'] = '1/2 tableta';

    final leido = medicamentoDeMapa(mapa);
    expect(leido.dosis.cantidad, 0.5);
    expect(leido.dosis.unidad, 'tableta');
  });

  test('las vistas RESUMEN_DIARIO y RACHA llevan el id del usuario', () {
    final r = ResumenDiario(
      usuarioId: 'u1',
      fecha: DateTime(2026, 10, 20),
      programadas: 4,
      tomadas: 3,
      omitidas: 1,
    );
    expect(r.usuarioId, 'u1');
    expect(r.porcentaje, 75);
    expect(const Racha(dias: 2, usuarioId: 'u1').usuarioId, 'u1');
  });

  test('la alerta pasa de pendiente a enviada o fallida sin perder sus datos', () {
    final a = AlertaCuidador(
      id: 'a1',
      tomaId: 't1',
      cuidadorId: 'c1',
      fechaHoraEnvio: DateTime(2026, 10, 28, 8, 30),
      estado: EstadoAlerta.pendiente,
    );
    expect(a.copyWith(estado: EstadoAlerta.enviada).estado, EstadoAlerta.enviada);
    expect(a.copyWith(estado: EstadoAlerta.fallida).tomaId, 't1');
    expect(a.copyWith(nota: 'Hablamos').estado, EstadoAlerta.pendiente);
  });

  test('quitar un cuidador borra también sus alertas', () async {
    final repo = MemoriaMediHoraRepository();
    await repo.guardarCuidador(
      Cuidador(
        id: 'c1',
        usuarioId: 'u1',
        nombre: 'Marta',
        parentesco: Parentesco.tryParse('Hija')!,
        contacto: const Contacto(
            tipo: TipoContacto.correo, valor: 'marta@correo.com'),
      ),
    );
    await repo.guardarAlerta(
      AlertaCuidador(
        id: 'a1',
        tomaId: 't1',
        cuidadorId: 'c1',
        fechaHoraEnvio: DateTime(2026, 10, 28, 8, 30),
        estado: EstadoAlerta.enviada,
      ),
    );
    await repo.eliminarCuidador('c1');
    expect(repo.cuidador('c1'), isNull);
    expect(repo.todasLasAlertas(), isEmpty);
  });
}
