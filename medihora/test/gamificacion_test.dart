import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/consumo_agua.dart';
import 'package:medihora/domain/entities/gamificacion.dart';
import 'package:medihora/domain/entities/toma.dart';
import 'package:medihora/domain/services/gamificacion_service.dart';
import 'package:medihora/domain/value_objects/estados.dart';

/// Pruebas de "Mi progreso y recompensas" (servicio puro, sin pantalla).
const GamificacionService _g = GamificacionService();
final DateTime _hoy = DateTime(2026, 11, 26, 21, 0); // jueves

int _n = 0;

Toma _toma(DateTime programada, EstadoToma estado,
    {Duration retraso = const Duration(minutes: 5), bool corregida = false, String med = 'm1'}) {
  _n++;
  return Toma(
    id: 't$_n',
    medicamentoId: med,
    fechaHoraProgramada: programada,
    estado: estado,
    fechaHoraConfirmacion: estado == EstadoToma.tomada ? programada.add(retraso) : null,
    origenConfirmacion: estado == EstadoToma.tomada ? OrigenConfirmacion.lista : null,
    estadoAnterior: corregida ? EstadoToma.omitida : null,
  );
}

DateTime _dia(int atras, [int hora = 8]) => DateTime(_hoy.year, _hoy.month, _hoy.day - atras, hora);

void main() {
  group('Puntos', () {
    test('sin registros no hay puntos y el mensaje anima a empezar', () {
      final p = _g.calcular(tomas: const [], ahora: _hoy);
      expect(p.puntos, 0);
      expect(p.nivel.numero, 1);
      expect(p.mensaje, contains('primera dosis'));
    });

    test('una dosis a tiempo vale 15 y una tardía 10', () {
      final p = _g.calcular(tomas: [
        _toma(_dia(0, 8), EstadoToma.tomada), // +5 min: a tiempo
        _toma(_dia(0, 14), EstadoToma.tomada, retraso: const Duration(hours: 2)),
      ], ahora: _hoy, logros: const []);
      final dosis = p.movimientos.where((m) => m.tipo == TipoMovimiento.dosis).toList();
      expect(dosis.map((m) => m.puntos).toList()..sort(), [10, 15]);
      expect(p.dosisATiempo, 1);
    });

    test('una toma omitida nunca resta puntos', () {
      final base = [_toma(_dia(1), EstadoToma.tomada)];
      final sinOmision = _g.calcular(tomas: base, ahora: _hoy, logros: const []);
      final conOmision = _g.calcular(
          tomas: [...base, _toma(_dia(1, 20), EstadoToma.omitida)], ahora: _hoy, logros: const []);
      // Pierde el bono de día completo, pero no se descuenta nada.
      expect(conOmision.puntos, sinOmision.puntos - ReglasPuntos.diaCompleto);
      expect(conOmision.movimientos.every((m) => m.puntos > 0), isTrue);
    });

    test('la misma dosis no suma dos veces', () {
      final t = _toma(_dia(2), EstadoToma.tomada);
      final p = _g.calcular(tomas: [t, t], ahora: _hoy, logros: const []);
      expect(p.movimientos.where((m) => m.clave == 'toma:${t.id}').length, 1);
      expect(p.dosisRegistradas, 1);
    });

    test('solo cuenta un registro válido (tomada con hora de confirmación)', () {
      final invalida = Toma(
        id: 'x',
        medicamentoId: 'm1',
        fechaHoraProgramada: _dia(1),
        estado: EstadoToma.tomada,
      );
      final p = _g.calcular(tomas: [invalida], ahora: _hoy);
      expect(p.puntos, 0);
      expect(p.dosisRegistradas, 0);
    });

    test('una toma corregida suma la dosis pero no el bono de puntualidad', () {
      final p = _g.calcular(
          tomas: [_toma(_dia(1), EstadoToma.tomada, corregida: true)], ahora: _hoy, logros: const []);
      expect(p.dosisATiempo, 0);
      expect(p.movimientos.firstWhere((m) => m.tipo == TipoMovimiento.dosis).puntos, ReglasPuntos.dosis);
    });

    test('las tomas futuras no cuentan', () {
      final p = _g.calcular(tomas: [_toma(_dia(-1), EstadoToma.tomada)], ahora: _hoy);
      expect(p.puntos, 0);
    });
  });

  group('Rachas, logros y niveles', () {
    test('tres días completos seguidos desbloquean "Tres días seguidos" con su fecha', () {
      final tomas = [for (var d = 3; d >= 1; d--) _toma(_dia(d), EstadoToma.tomada)];
      final p = _g.calcular(tomas: tomas, ahora: _hoy);
      expect(p.rachaActual, 3);
      final racha3 = p.logros.firstWhere((l) => l.definicion.codigo == 'racha_3');
      expect(racha3.desbloqueado, isTrue);
      expect(racha3.desbloqueadoEn!.day, _dia(1).day);
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'primera_dosis').desbloqueado, isTrue);
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'racha_7').desbloqueado, isFalse);
    });

    test('un día incompleto reinicia la racha pero conserva la mejor', () {
      final tomas = [
        for (var d = 6; d >= 4; d--) _toma(_dia(d), EstadoToma.tomada),
        _toma(_dia(3), EstadoToma.omitida),
        _toma(_dia(2), EstadoToma.tomada),
        _toma(_dia(1), EstadoToma.tomada),
      ];
      final p = _g.calcular(tomas: tomas, ahora: _hoy);
      expect(p.rachaActual, 2);
      expect(p.mejorRacha, 3);
      // El logro ganado no se pierde.
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'racha_3').desbloqueado, isTrue);
    });

    test('hoy con dosis pendientes no rompe la racha', () {
      final tomas = [
        _toma(_dia(2), EstadoToma.tomada),
        _toma(_dia(1), EstadoToma.tomada),
        _toma(DateTime(_hoy.year, _hoy.month, _hoy.day, 22), EstadoToma.pendiente),
      ];
      expect(_g.calcular(tomas: tomas, ahora: _hoy).rachaActual, 2);
    });

    test('el administrador puede desactivar un logro', () {
      final tomas = [_toma(_dia(1), EstadoToma.tomada)];
      final sinPrimera = logrosPredeterminados
          .map((l) => l.codigo == 'primera_dosis' ? l.copiarCon(activo: false) : l)
          .toList();
      final p = _g.calcular(tomas: tomas, ahora: _hoy, logros: sinPrimera);
      expect(p.logros.any((l) => l.definicion.codigo == 'primera_dosis'), isFalse);
    });

    test('niveles por puntos', () {
      expect(Nivel.de(0).numero, 1);
      expect(Nivel.de(99).numero, 1);
      expect(Nivel.de(100).numero, 2);
      expect(Nivel.de(250).nombre, 'Comprometido');
      expect(Nivel.de(10000).siguiente, isNull);
      expect(Nivel.de(175).avance(175), closeTo(0.5, 0.001));
    });

    test('logros de agua: días con la meta cumplida y vasos con medicina', () {
      final agua = [
        for (var d = 3; d >= 1; d--)
          ConsumoAgua(
            id: 'a$d',
            usuarioId: 'u',
            fechaHora: _dia(d, 10),
            mililitros: 2000,
            conMedicina: true,
          ),
      ];
      final p = _g.calcular(tomas: const [], ahora: _hoy, agua: agua, metaAguaMl: 2000);
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'agua_3').desbloqueado, isTrue);
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'agua_medicina_5').progreso, 3);
    });
  });

  group('Recompensas y retos', () {
    test('las recompensas se desbloquean al cruzar su umbral', () {
      // 7 días completos: 7×15 + 7×20 + logros (10+20+30+70) = 375 puntos.
      final tomas = [for (var d = 7; d >= 1; d--) _toma(_dia(d), EstadoToma.tomada)];
      final p = _g.calcular(tomas: tomas, ahora: _hoy);
      expect(p.puntos, greaterThanOrEqualTo(300));
      final porCodigo = {for (final r in p.recompensas) r.recompensa.codigo: r};
      expect(porCodigo['insignia_bronce']!.desbloqueada, isTrue);
      expect(porCodigo['insignia_plata']!.desbloqueada, isTrue);
      expect(porCodigo['insignia_oro']!.desbloqueada, isFalse);
    });

    test('reto semanal: 5 días completos en la semana suman una sola vez', () {
      // Lunes 23 a viernes 27 no: hoy es jueves 26 → lunes a jueves = 4 días, más el domingo 22 de otra semana.
      final lunes = GamificacionService.inicioSemana(_hoy);
      final tomas = [
        for (var i = 0; i < 4; i++) _toma(DateTime(lunes.year, lunes.month, lunes.day + i, 8), EstadoToma.tomada),
      ];
      var p = _g.calcular(tomas: tomas, ahora: _hoy);
      final reto = p.retos.firstWhere((r) => r.titulo == 'Semana constante');
      expect(reto.actual, 4);
      expect(reto.completado, isFalse);
      expect(p.movimientos.any((m) => m.clave.startsWith('semana:')), isFalse);

      // Una semana anterior completa (lunes a viernes).
      final pasado = DateTime(lunes.year, lunes.month, lunes.day - 7);
      p = _g.calcular(tomas: [
        ...tomas,
        for (var i = 0; i < 5; i++) _toma(DateTime(pasado.year, pasado.month, pasado.day + i, 8), EstadoToma.tomada),
      ], ahora: _hoy);
      expect(p.movimientos.where((m) => m.clave.startsWith('semana:')).length, 1);
    });

    test('el reto diario refleja las tomas de hoy', () {
      final tomas = [
        _toma(DateTime(_hoy.year, _hoy.month, _hoy.day, 8), EstadoToma.tomada),
        _toma(DateTime(_hoy.year, _hoy.month, _hoy.day, 20), EstadoToma.pendiente),
      ];
      final diario = _g.calcular(tomas: tomas, ahora: _hoy).retos.first;
      expect(diario.periodo, PeriodoReto.diario);
      expect(diario.actual, 1);
      expect(diario.meta, 2);
    });

    test('después de un olvido el mensaje es positivo', () {
      final tomas = [
        _toma(_dia(1), EstadoToma.omitida),
        _toma(DateTime(_hoy.year, _hoy.month, _hoy.day, 22), EstadoToma.pendiente),
        _toma(_dia(5), EstadoToma.tomada),
      ];
      final m = _g.calcular(tomas: tomas, ahora: _hoy).mensaje;
      expect(m, contains('oportunidad'));
    });
  });
}
