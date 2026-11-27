import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/value_objects/resumen_agua.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

final DateTime _ahora = DateTime(2026, 10, 28, 10, 0);

Future<AppState> _paciente() async {
  final app = AppState(
    repo: MemoriaMediHoraRepository(),
    avisos: _SinAviso(),
    alertas: AlertaFalsa(),
    reloj: () => _ahora,
  );
  addTearDown(app.dispose);
  expect(
    await app.registrar(
      nombre: 'Ana',
      edad: '70',
      correo: 'ana@correo.com',
      contrasena: 'clave1234',
    consentimiento: true,
    ),
    isNull,
  );
  await pumpEventQueue();
  return app;
}

void main() {
  group('ResumenAgua', () {
    test('calcula progreso, faltante y meta cumplida', () {
      final r = ResumenAgua(fecha: _ahora, consumidoMl: 500, metaMl: 2000);
      expect(r.progreso, 0.25);
      expect(r.porcentaje, 25);
      expect(r.cumplida, isFalse);
      expect(r.faltanteMl, 1500);
      expect(r.vasosFaltantes, 6);

      final de = ResumenAgua(fecha: _ahora, consumidoMl: 2500, metaMl: 2000);
      expect(de.progreso, 1.0);
      expect(de.cumplida, isTrue);
      expect(de.faltanteMl, 0);
    });
  });

  group('Agua en la app', () {
    test('registra agua, llega a la meta y deshace un registro', () async {
      final app = await _paciente();
      expect(app.metaAguaMl, metaAguaPorDefectoMl);

      expect(await app.registrarAgua(250, conMedicina: true), isNull);
      expect(await app.registrarAgua(500), isNull);
      expect(app.resumenAguaDe(_ahora).consumidoMl, 750);
      expect(app.consumosAguaDe(_ahora).where((c) => c.conMedicina).length, 1);

      expect(await app.fijarMetaAgua(750), isNull);
      expect(app.resumenAguaDe(_ahora).cumplida, isTrue);
      expect(app.diasSeguidosAgua, 1);

      await app.deshacerAgua(app.consumosAguaDe(_ahora).first.id);
      expect(app.resumenAguaDe(_ahora).cumplida, isFalse);
    });

    test('rechaza cantidades y metas fuera de rango', () async {
      final app = await _paciente();
      expect(await app.registrarAgua(10), isNotNull);
      expect(await app.registrarAgua(5000), isNotNull);
      expect(await app.fijarMetaAgua(100), isNotNull);
      expect(await app.fijarMetaAgua(9000), isNotNull);
    });

    test('el agua y la meta sobreviven al guardar y cargar JSON', () async {
      final repo = MemoriaMediHoraRepository();
      final app = AppState(
        repo: repo,
        avisos: _SinAviso(),
        alertas: AlertaFalsa(),
        reloj: () => _ahora,
      );
      addTearDown(app.dispose);
      await app.registrar(
        nombre: 'Ana',
        edad: '70',
        correo: 'ana@correo.com',
        contrasena: 'clave1234',
      consentimiento: true,
      );
      await app.registrarAgua(300, conMedicina: true);
      await app.fijarMetaAgua(1800);

      final otro = MemoriaMediHoraRepository()..cargarDesdeJson(repo.aJson());
      final id = repo.usuarios().first.id;
      expect(otro.metaAguaDe(id), 1800);
      expect(otro.consumosAguaDe(id).single.mililitros, 300);
      expect(otro.consumosAguaDe(id).single.conMedicina, isTrue);
    });
  });
}
