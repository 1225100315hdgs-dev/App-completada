import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/datos_demo.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/builders/medicamento_builder.dart';
import 'package:medihora/domain/entities/notificacion.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/permisos.dart';
import 'package:medihora/domain/value_objects/rol.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

/// Pruebas de la versión 2: profesional de salud, permisos, notificaciones sin
/// duplicados, gamificación integrada, catálogos y bitácora.
class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

final DateTime _ahora = DateTime(2026, 10, 16, 15, 0);

Future<(AppState, MemoriaMediHoraRepository)> _app({DateTime? ahora}) async {
  final repo = MemoriaMediHoraRepository();
  await sembrarDatosDemo(repo, _ahora);
  final app = AppState(
    repo: repo,
    avisos: _SinAviso(),
    alertas: AlertaFalsa(),
    reloj: () => ahora ?? _ahora,
  );
  addTearDown(app.dispose);
  return (app, repo);
}

Future<AppState> _como(String correo, {MemoriaMediHoraRepository? repo}) async {
  final app = repo == null
      ? (await _app()).$1
      : AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => _ahora);
  if (repo != null) addTearDown(app.dispose);
  expect(await app.iniciarSesion(correo, contrasenaDemo), isNull);
  await pumpEventQueue();
  return app;
}

/// Paciente nueva con una medicina a las 15:00 (toca ahora mismo).
Future<AppState> _pacienteNueva(MemoriaMediHoraRepository repo) async {
  final app = AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => _ahora);
  addTearDown(app.dispose);
  expect(
    await app.registrar(
      nombre: 'Lucía',
      edad: '66',
      correo: 'lucia@correo.com',
      contrasena: 'clave1234',
      consentimiento: true,
    ),
    isNull,
  );
  final med = MedicamentoBuilder()
      .conUsuario(app.usuario!.id)
      .conNombre('Omeprazol')
      .conDosis(Dosis.desdeCampos('1', 'cápsula'))
      .conHorario(const Horario(hora: 15, minuto: 0))
      .conFechaInicio(DateTime(2026, 10, 16, 15, 0))
      .conFechaAlta(DateTime(2026, 10, 16, 14, 0))
      .construir();
  await app.guardarMedicamento(med);
  await pumpEventQueue();
  return app;
}

void main() {
  group('Registro y roles', () {
    test('existen 4 roles y el administrador no se puede elegir al registrarse', () async {
      expect(RolUsuario.values.length, 4);
      expect(RolUsuarioX.registrables.contains(RolUsuario.admin), isFalse);
      final (app, _) = await _app();
      final error = await app.registrar(
        nombre: 'Intruso',
        edad: '30',
        correo: 'intruso@x.com',
        contrasena: 'clave1234',
        rol: RolUsuario.admin,
        consentimiento: true,
      );
      expect(error, isNotNull);
      expect(app.haySesion, isFalse);
    });

    test('la contraseña nueva exige 8 caracteres con letras y números', () async {
      final (app, _) = await _app();
      for (final mala in ['corta1', 'sololetras', '12345678']) {
        expect(
          await app.registrar(nombre: 'Eva', edad: '40', correo: 'eva@x.com', contrasena: mala, consentimiento: true),
          isNotNull,
        );
      }
      expect(
        await app.registrar(
            nombre: 'Eva', edad: '40', correo: 'eva@x.com', contrasena: 'segura2026', consentimiento: true),
        isNull,
      );
    });

    test('un profesional puede registrarse y ve su panel vacío', () async {
      final (app, _) = await _app();
      expect(
        await app.registrar(
          nombre: 'Dr. Mario',
          edad: '50',
          correo: 'mario@clinica.com',
          contrasena: 'clave1234',
          rol: RolUsuario.profesional,
          consentimiento: true,
        ),
        isNull,
      );
      expect(app.rol, RolUsuario.profesional);
      expect(app.pacientesAutorizados, isEmpty);
    });

    test('cada rol tiene permisos separados', () {
      expect(tienePermiso(RolUsuario.paciente, Permiso.registrarMisTomas), isTrue);
      expect(tienePermiso(RolUsuario.cuidador, Permiso.registrarMisTomas), isFalse);
      expect(tienePermiso(RolUsuario.profesional, Permiso.registrarObservaciones), isTrue);
      expect(tienePermiso(RolUsuario.cuidador, Permiso.registrarObservaciones), isFalse);
      expect(tienePermiso(RolUsuario.admin, Permiso.verBitacora), isTrue);
      expect(tienePermiso(RolUsuario.paciente, Permiso.verBitacora), isFalse);
    });
  });

  group('Profesional de salud', () {
    test('ve solo a los pacientes que lo autorizaron', () async {
      final doc = await _como(correoProfesionalDemo);
      expect(doc.pacientesAutorizados.map((p) => p.nombre).toList(), ['Rosa']);
      expect(doc.puedeVerPaciente('demo-rosa'), isTrue);
      expect(doc.medicamentosDePaciente('demo-rosa').length, 2);
      expect(doc.tomasDePaciente('demo-rosa'), isNotEmpty);
      expect(doc.progresoDePaciente('demo-rosa'), isNotNull);
    });

    test('registra observaciones y la paciente recibe la notificación', () async {
      final (_, repo) = await _app();
      final doc = await _como(correoProfesionalDemo, repo: repo);
      expect(await doc.registrarObservacion('demo-rosa', 'Ok'), isNotNull); // muy corta
      expect(await doc.registrarObservacion('demo-rosa', 'Continuar con el mismo esquema.'), isNull);
      await pumpEventQueue();
      final rosa = await _como(correoPacienteDemo, repo: repo);
      expect(rosa.misObservaciones.length, 2);
      expect(rosa.misNotificaciones.any((n) => n.tipo == TipoNotificacion.observacion), isTrue);
    });

    test('no puede confirmar dosis ni ver pacientes ajenos', () async {
      final (_, repo) = await _app();
      final rosa = await _como(correoPacienteDemo, repo: repo);
      final toma = rosa.tomasDe(_ahora).first;
      final doc = await _como(correoProfesionalDemo, repo: repo);
      expect(await doc.confirmarToma(toma.toma.id, OrigenConfirmacion.lista), isFalse);
      expect(repo.toma(toma.toma.id)!.estado, EstadoToma.pendiente);
      expect(doc.puedeVerPaciente('otro-paciente'), isFalse);
      expect(doc.medicamentosDePaciente('otro-paciente'), isEmpty);
    });

    test('al revocar el acceso deja de ver a la paciente', () async {
      final (_, repo) = await _app();
      final rosa = await _como(correoPacienteDemo, repo: repo);
      expect(rosa.misProfesionales.length, 1);
      await rosa.revocarProfesional(rosa.misProfesionales.first.id);
      expect(rosa.misProfesionales, isEmpty);
      final doc = await _como(correoProfesionalDemo, repo: repo);
      expect(doc.pacientesAutorizados, isEmpty);
      expect(doc.puedeVerPaciente('demo-rosa'), isFalse);
      expect(await doc.registrarObservacion('demo-rosa', 'Nota sin permiso alguno.'), isNotNull);
    });

    test('el cuidador no puede registrar observaciones', () async {
      final marta = await _como(correoCuidadorDemo);
      expect(marta.puedeVerPaciente('demo-rosa'), isTrue);
      expect(await marta.registrarObservacion('demo-rosa', 'Nota de una cuidadora.'), isNotNull);
    });

    test('el paciente autoriza a un profesional por correo sin duplicarlo', () async {
      final rosa = await _como(correoPacienteDemo);
      expect(await rosa.agregarProfesional(correo: 'no-es-correo'), isNotNull);
      expect(await rosa.agregarProfesional(correo: correoProfesionalDemo), isNotNull); // ya autorizada
      expect(await rosa.agregarProfesional(correo: 'nuevo@clinica.com', nombre: 'Dr. Nuevo'), isNull);
      expect(rosa.misProfesionales.length, 2);
    });
  });

  group('Notificaciones', () {
    test('confirmar una dosis notifica una sola vez', () async {
      final repo = MemoriaMediHoraRepository();
      final app = await _pacienteNueva(repo);
      final toma = app.tomasDe(_ahora).first;
      expect(await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista), isTrue);
      expect(await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista), isFalse);
      await pumpEventQueue();
      final confirmaciones =
          app.misNotificaciones.where((n) => n.tipo == TipoNotificacion.confirmacion).toList();
      expect(confirmaciones.length, 1);
    });

    test('el repositorio rechaza una notificación con la misma clave', () async {
      final repo = MemoriaMediHoraRepository();
      final n = Notificacion(
        id: 'n1',
        usuarioId: 'u1',
        tipo: TipoNotificacion.sistema,
        titulo: 'Hola',
        mensaje: '...',
        fecha: _ahora,
        clave: 'unica',
      );
      expect(await repo.guardarNotificacion(n), isTrue);
      expect(
        await repo.guardarNotificacion(Notificacion(
          id: 'n2',
          usuarioId: 'u1',
          tipo: TipoNotificacion.sistema,
          titulo: 'Hola otra vez',
          mensaje: '...',
          fecha: _ahora,
          clave: 'unica',
        )),
        isFalse,
      );
      expect(repo.notificacionesDe('u1').length, 1);
    });

    test('marcar como leídas', () async {
      final repo = MemoriaMediHoraRepository();
      final app = await _pacienteNueva(repo);
      await pumpEventQueue();
      expect(app.notificacionesSinLeer, greaterThan(0));
      await app.marcarNotificacionesLeidas();
      expect(app.notificacionesSinLeer, 0);
    });

    test('un tipo desactivado por el administrador no se genera', () async {
      final repo = MemoriaMediHoraRepository();
      final conf = repo.configuracionSistema();
      await repo.guardarConfiguracionSistema(conf.copiarCon(
        tiposActivos: {...conf.tiposActivos}..remove(TipoNotificacion.confirmacion),
      ));
      final app = await _pacienteNueva(repo);
      final toma = app.tomasDe(_ahora).first;
      await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      expect(app.misNotificaciones.any((n) => n.tipo == TipoNotificacion.confirmacion), isFalse);
    });
  });

  group('Mi progreso y recompensas', () {
    test('la primera dosis da puntos, una insignia y la celebración', () async {
      final repo = MemoriaMediHoraRepository();
      final app = await _pacienteNueva(repo);
      expect(app.progreso.puntos, 0);
      final toma = app.tomasDe(_ahora).first;
      await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      final p = app.progreso;
      // 15 (a tiempo) + 20 (día completo) + 10 (primer paso) + 20 (primer día completo)
      expect(p.puntos, 65);
      expect(app.celebraciones.value.map((l) => l.definicion.codigo), containsAll(['primera_dosis', 'primer_dia']));
      expect(app.misNotificaciones.where((n) => n.tipo == TipoNotificacion.logro).length, 2);
      app.celebracionesMostradas();
      expect(app.celebraciones.value, isEmpty);
    });

    test('el progreso de la paciente de ejemplo se calcula desde su historial', () async {
      final rosa = await _como(correoPacienteDemo);
      final p = rosa.progreso;
      expect(p.dosisRegistradas, 8);
      expect(p.logros.firstWhere((l) => l.definicion.codigo == 'primera_dosis').desbloqueado, isTrue);
      expect(p.puntos, greaterThan(100));
      expect(p.recompensas.first.desbloqueada, isTrue);
      expect(rosa.logros.length, p.logros.length);
    });

    test('cuidador y profesional solo ven progreso de pacientes autorizados', () async {
      final marta = await _como(correoCuidadorDemo);
      expect(marta.progresoDePaciente('demo-rosa'), isNotNull);
      expect(marta.progresoDePaciente('demo-admin'), isNull);
    });
  });

  group('Administrador', () {
    test('edita puntos de un logro y el progreso lo refleja', () async {
      final (_, repo) = await _app();
      final rosa1 = await _como(correoPacienteDemo, repo: repo);
      final antes = rosa1.progreso.puntos;
      final admin = await _como(correoAdminDemo, repo: repo);
      expect(await admin.editarLogro('primera_dosis', puntos: 110, activo: true), isNull);
      final rosa2 = await _como(correoPacienteDemo, repo: repo);
      expect(rosa2.progreso.puntos, antes + 100);
    });

    test('solo el administrador edita catálogos y configuración', () async {
      final (_, repo) = await _app();
      final rosa = await _como(correoPacienteDemo, repo: repo);
      expect(await rosa.editarLogro('primera_dosis', puntos: 999, activo: true), isNotNull);
      expect(await rosa.guardarMedicamentoCatalogo(nombre: 'X', presentacion: 'Y'), isNotNull);
      final admin = await _como(correoAdminDemo, repo: repo);
      final n = admin.catalogoMedicamentos.length;
      expect(await admin.guardarMedicamentoCatalogo(nombre: 'Ibuprofeno', presentacion: 'Tableta 400 mg'), isNull);
      expect(await admin.guardarMedicamentoCatalogo(nombre: 'ibuprofeno', presentacion: 'tableta 400 mg'), isNotNull);
      expect(admin.catalogoMedicamentos.length, n + 1);
    });

    test('apagar la gamificación la oculta para los pacientes', () async {
      final (_, repo) = await _app();
      final admin = await _como(correoAdminDemo, repo: repo);
      await admin.guardarConfiguracion(admin.configuracion.copiarCon(gamificacionActiva: false));
      final rosa = await _como(correoPacienteDemo, repo: repo);
      expect(rosa.gamificacionActiva, isFalse);
    });

    test('la bitácora registra acciones y solo la ve el administrador', () async {
      final (_, repo) = await _app();
      final rosa = await _como(correoPacienteDemo, repo: repo);
      expect(rosa.bitacora, isEmpty);
      final admin = await _como(correoAdminDemo, repo: repo);
      await pumpEventQueue();
      expect(admin.bitacora.where((e) => e.accion == 'iniciar_sesion').length, greaterThanOrEqualTo(2));
      expect(admin.cumplimientoGlobal(7).length, 7);
      expect(admin.resumenAdmin.profesionales, 1);
    });
  });
}
