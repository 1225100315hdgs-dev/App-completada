import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/builders/medicamento_builder.dart';
import 'package:medihora/domain/entities/cuidador.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/value_objects/ajustes_avisos.dart';
import 'package:medihora/domain/value_objects/contacto.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/parentesco.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

/// 10 a.m.: la toma de las 9:00 ya pasó pero sigue pendiente.
final DateTime _ahora = DateTime(2026, 10, 29, 10, 0);

class _Contexto {
  _Contexto(this.app, this.alertas, this.repo);

  final AppState app;
  final AlertaFalsa alertas;
  final MemoriaMediHoraRepository repo;
}

Future<_Contexto> _paciente({bool conCuidador = true, bool verificado = true}) async {
  final repo = MemoriaMediHoraRepository();
  final alertas = AlertaFalsa();
  final app = AppState(
    repo: repo,
    avisos: _SinAviso(),
    alertas: alertas,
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

  final med = MedicamentoBuilder()
      .conUsuario(app.usuario!.id)
      .conNombre('Losartán')
      .conDosis(Dosis.desdeCampos('1', 'tableta'))
      .conHorario(const Horario(hora: 9, minuto: 0))
      .conFechaInicio(DateTime(2026, 10, 29, 9, 0))
      .conDuracionDias(null)
      .conFechaAlta(_ahora)
      .construir();
  await app.guardarMedicamento(med);

  if (conCuidador) {
    await app.guardarCuidador(
      Cuidador(
        id: 'c1',
        usuarioId: app.usuario!.id,
        nombre: 'Marta',
        parentesco: Parentesco.tryParse('hija')!,
        contacto: Contacto.tryParse('4181234567')!,
        verificado: verificado,
      ),
    );
  }
  return _Contexto(app, alertas, repo);
}

void main() {
  group('Registro y perfil', () {
    test('el registro exige el consentimiento de datos personales y de salud', () async {
      final app = AppState(
        repo: MemoriaMediHoraRepository(),
        avisos: _SinAviso(),
        alertas: AlertaFalsa(),
        reloj: () => _ahora,
      );
      addTearDown(app.dispose);
      expect(
        await app.registrar(
            nombre: 'Ana', edad: '70', correo: 'ana@correo.com', contrasena: 'clave1234'),
        isNotNull,
      );
      expect(app.haySesion, isFalse);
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
      expect(app.usuario!.consentimientoEn, isNotNull);
      // La contraseña nunca queda en texto legible.
      expect(app.usuario!.contrasenaHash, isNot('clave1234'));
    });

    test('editar perfil valida y no permite un correo repetido', () async {
      final c = await _paciente(conCuidador: false);
      expect(
          await c.app
              .actualizarPerfil(nombre: 'Ana M.', edad: '71', correo: 'ana2@correo.com'),
          isNull);
      expect(c.app.usuario!.nombre, 'Ana M.');
      expect(c.app.usuario!.edad, 71);
      expect(
          await c.app.actualizarPerfil(nombre: '', edad: '71', correo: 'ana2@correo.com'),
          isNotNull);
      expect(
          await c.app.actualizarPerfil(nombre: 'Ana', edad: '500', correo: 'ana2@correo.com'),
          isNotNull);
    });

    test('cambiar contraseña pide la actual y guarda solo el hash', () async {
      final c = await _paciente(conCuidador: false);
      expect(await c.app.cambiarContrasena('mala', 'nueva2026'), isNotNull);
      expect(await c.app.cambiarContrasena('clave1234', 'abc'), isNotNull);
      expect(await c.app.cambiarContrasena('clave1234', 'nueva2026'), isNull);
      await c.app.cerrarSesion();
      expect(await c.app.iniciarSesion('ana@correo.com', 'clave1234'), isNotNull);
      expect(await c.app.iniciarSesion('ana@correo.com', 'nueva2026'), isNull);
    });

    test('exportar datos no incluye la contraseña', () async {
      final c = await _paciente();
      final texto = c.app.exportacionDatos;
      expect(texto, contains('Losartán'));
      expect(texto, contains('Marta'));
      expect(texto, isNot(contains('contrasena')));
    });

    test('eliminar la cuenta pide la contraseña y borra todo lo suyo', () async {
      final c = await _paciente();
      final id = c.app.usuario!.id;
      expect(await c.app.eliminarCuenta('incorrecta'), isNotNull);
      expect(c.app.haySesion, isTrue);
      expect(await c.app.eliminarCuenta('clave1234'), isNull);
      expect(c.app.haySesion, isFalse);
      expect(c.repo.usuarioPorId(id), isNull);
      expect(c.repo.medicamentosDe(id), isEmpty);
      expect(c.repo.cuidadoresDe(id), isEmpty);
      expect(c.repo.todasLasTomas(), isEmpty);
    });
  });

  group('Medicamentos: desactivar en lugar de borrar', () {
    test('desactivar conserva el historial y deja de generar tomas', () async {
      final c = await _paciente(conCuidador: false);
      final med = c.app.medicamentos.single;
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      expect(await c.app.confirmarToma(toma.id, OrigenConfirmacion.lista), isTrue);

      expect(await c.app.desactivarMedicamento(med.id), isTrue);
      expect(c.app.medicamentoPorId(med.id)!.activo, isFalse);
      // La toma ya confirmada se conserva.
      expect(c.repo.toma(toma.id)!.estado, EstadoToma.tomada);
      expect(c.app.tomasDeMedicamento(med.id), isNotEmpty);

      // Ya no se generan tomas nuevas para un medicamento inactivo.
      await c.app.seguimiento.generarTomas(c.app.usuario!.id, DateTime(2026, 10, 30, 7, 0));
      expect(c.repo.tomasDe(c.app.usuario!.id).length, 1);
      expect(c.app.proximasTomas(c.app.medicamentoPorId(med.id)!), isEmpty);

      expect(await c.app.reactivarMedicamento(med.id), isTrue);
      expect(c.app.medicamentoPorId(med.id)!.activo, isTrue);
    });

    test('editar un medicamento reprograma solo sus tomas futuras', () async {
      final c = await _paciente(conCuidador: false);
      final med = c.app.medicamentos.single;
      final editado = MedicamentoBuilder()
          .conId(med.id)
          .conUsuario(med.usuarioId)
          .conNombre('Losartán 50')
          .conDosis(med.dosis)
          .conHorario(const Horario(hora: 21, minuto: 0))
          .conFechaInicio(DateTime(2026, 10, 29, 21, 0))
          .conFechaAlta(med.fechaAlta)
          .construir();
      expect(await c.app.actualizarMedicamento(editado), isNotNull);
      expect(c.app.medicamentoPorId(med.id)!.nombre, 'Losartán 50');
      // La toma de las 9:00 ya había pasado (historial): se conserva.
      final horas = c.repo
          .tomasDe(c.app.usuario!.id)
          .map((t) => t.fechaHoraProgramada.hour)
          .toSet();
      expect(horas, containsAll(<int>[9, 21]));
    });
  });

  group('Tomas: omitir y corregir', () {
    test('omitir a mano registra fecha, origen y avisa al cuidador verificado', () async {
      final c = await _paciente();
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      expect(await c.app.omitirToma(toma.id), isTrue);
      final t = c.repo.toma(toma.id)!;
      expect(t.estado, EstadoToma.omitida);
      expect(t.fechaHoraConfirmacion, _ahora);
      expect(t.origenConfirmacion, OrigenConfirmacion.lista);
      expect(c.alertas.mensajes.length, 1);
      expect(c.app.misAlertas.single.alerta.tipo, TipoAlerta.omitida);
      // No se puede confirmar dos veces.
      expect(await c.app.confirmarToma(toma.id, OrigenConfirmacion.lista), isFalse);
      expect(await c.app.omitirToma(toma.id), isFalse);
    });

    test('un cuidador sin verificar no recibe avisos', () async {
      final c = await _paciente(verificado: false);
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      await c.app.omitirToma(toma.id);
      expect(c.alertas.mensajes, isEmpty);
      expect(c.app.misAlertas, isEmpty);
    });

    test('corregir conserva el estado anterior y solo se hace una vez', () async {
      final c = await _paciente(conCuidador: false);
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      // No se corrige una toma que no está omitida.
      expect(await c.app.corregirToma(toma.id), isNotNull);
      await c.app.omitirToma(toma.id);
      expect(await c.app.corregirToma(toma.id), isNull);
      final t = c.repo.toma(toma.id)!;
      expect(t.estado, EstadoToma.tomada);
      expect(t.estadoAnterior, EstadoToma.omitida);
      expect(t.fechaHoraCorreccion, _ahora);
      expect(t.corregida, isTrue);
      expect(await c.app.corregirToma(toma.id), isNotNull);
    });
  });

  group('Recordatorios y reglas de aviso', () {
    test('activar y desactivar un recordatorio pendiente', () async {
      final c = await _paciente(conCuidador: false);
      final x = c.app.misRecordatorios.single;
      expect(x.recordatorio.estado, EstadoRecordatorio.programado);
      expect(await c.app.alternarRecordatorio(x.recordatorio.id), isTrue);
      expect(c.app.misRecordatorios.single.recordatorio.estado,
          EstadoRecordatorio.cancelado);
      expect(await c.app.alternarRecordatorio(x.recordatorio.id), isTrue);
      expect(c.app.misRecordatorios.single.recordatorio.estado,
          EstadoRecordatorio.programado);
    });

    test('aviso por toma sin confirmar antes de que se omita', () async {
      final c = await _paciente();
      final id = c.app.usuario!.id;
      await c.app.guardarAjustesAvisos(const AjustesAvisos(
        avisarSiOmitida: true,
        avisarSiSinConfirmar: true,
      ));
      // 9:20: pasaron 20 min (más de 15, menos de 30).
      final r = await c.app.seguimiento.omitirVencidas(id, DateTime(2026, 10, 29, 9, 20));
      expect(r.tomasOmitidas, 0);
      expect(r.alertas.single.tipo, TipoAlerta.sinConfirmar);
      // Una sola vez.
      final otra = await c.app.seguimiento.omitirVencidas(id, DateTime(2026, 10, 29, 9, 25));
      expect(otra.alertas, isEmpty);
      // A los 30 minutos se omite y se manda la alerta de omisión.
      final fin = await c.app.seguimiento.omitirVencidas(id, DateTime(2026, 10, 29, 9, 31));
      expect(fin.tomasOmitidas, 1);
      expect(fin.alertas.single.tipo, TipoAlerta.omitida);
    });

    test('con el aviso por omisión apagado no se avisa', () async {
      final c = await _paciente();
      await c.app.guardarAjustesAvisos(const AjustesAvisos(avisarSiOmitida: false));
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      await c.app.omitirToma(toma.id);
      expect(c.alertas.mensajes, isEmpty);
    });
  });

  group('Observaciones del esquema', () {
    test('varias horas al día y fin de tratamiento', () async {
      final c = await _paciente(conCuidador: false);
      final med = MedicamentoBuilder()
          .conUsuario(c.app.usuario!.id)
          .conNombre('Vitamina')
          .conDosis(Dosis.desdeCampos('1', 'cápsula'))
          .conHorario(const Horario(hora: 8, minuto: 0))
          .conHorariosAdicionales(const [
            Horario(hora: 14, minuto: 0),
            Horario(hora: 21, minuto: 0),
          ])
          .conFechaInicio(DateTime(2026, 10, 29, 8, 0))
          .conDuracionDias(2)
          .conFechaAlta(_ahora)
          .construir();
      final horas = med.tomasDelDia(DateTime(2026, 10, 29)).map((t) => t.hour).toList();
      expect(horas, [8, 14, 21]);
      expect(med.tomasDelDia(DateTime(2026, 10, 30)).length, 3);
      // El tratamiento dura 2 días: el tercero ya no tiene tomas.
      expect(med.tomasDelDia(DateTime(2026, 10, 31)), isEmpty);
      expect(med.fechaFin, DateTime(2026, 10, 31, 8, 0));
      final proximas = c.app.proximasTomas(med, cantidad: 4);
      expect(proximas.map((t) => t.hour).toList(), [14, 21, 8, 14]);
    });

    test('las existencias bajan con cada toma confirmada', () async {
      final c = await _paciente(conCuidador: false);
      final med = c.app.medicamentos.single;
      expect(await c.app.reabastecerMedicamento(med.id, 2), isNull);
      final toma = c.repo.tomasDe(c.app.usuario!.id).single;
      await c.app.confirmarToma(toma.id, OrigenConfirmacion.lista);
      final actual = c.app.medicamentoPorId(med.id)!;
      expect(actual.existencias, 1);
      expect(actual.pocasExistencias, isTrue);
      expect(await c.app.reabastecerMedicamento(med.id, -1), isNotNull);
    });

    test('la edad se calcula con la fecha de nacimiento', () async {
      final app = AppState(
        repo: MemoriaMediHoraRepository(),
        avisos: _SinAviso(),
        alertas: AlertaFalsa(),
        reloj: () => _ahora,
      );
      addTearDown(app.dispose);
      expect(
        await app.registrar(
          nombre: 'Rosa',
          fechaNacimiento: DateTime(1950, 11, 1),
          correo: 'rosa@x.com',
          contrasena: 'clave1234',
          consentimiento: true,
        ),
        isNull,
      );
      // El 29 de octubre de 2026 todavía no cumple 76.
      expect(app.usuario!.edadEn(_ahora), 75);
      expect(app.usuario!.edadEn(DateTime(2026, 11, 1)), 76);
      expect(
        await app.actualizarPerfil(
            nombre: 'Rosa', fechaNacimiento: DateTime(2030, 1, 1), correo: 'rosa@x.com'),
        isNotNull,
      );
    });

    test('se guarda la zona horaria y se detecta un cambio', () async {
      final c = await _paciente(conCuidador: false);
      expect(c.app.usuario!.zonaHoraria, c.app.zonaDelDispositivo);
      expect(c.app.zonaCambio, isFalse);
    });
  });
}
