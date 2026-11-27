import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/datos_demo.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/builders/medicamento_builder.dart';
import 'package:medihora/domain/entities/cuidador.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/entities/notificacion.dart';
import 'package:medihora/domain/entities/solicitud_seguimiento.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/services/notificador_dispositivo.dart';
import 'package:medihora/domain/services/planificador_recordatorios.dart';
import 'package:medihora/domain/services/servicio_push.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/preferencias_notificacion.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

/// Pruebas del sistema de notificaciones (sección 11): planificación de recordatorios,
/// preferencias, push, cuidadores autorizados, contador y lectura.

class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

/// Dispositivo falso: guarda lo que se programó y lo que se mostró.
class _DispositivoFalso implements NotificadorDispositivo {
  List<RecordatorioProgramado> programados = [];
  final List<String> mostrados = [];
  int vecesProgramado = 0;
  bool permiso = true;

  @override
  bool get puedeProgramar => true;

  @override
  Future<void> inicializar({void Function(String? payload)? alTocar}) async {}

  @override
  Future<bool> pedirPermiso() async => permiso;

  @override
  Future<void> programar(List<RecordatorioProgramado> lista) async {
    vecesProgramado++;
    programados = List.of(lista);
  }

  @override
  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String mensaje,
    String? payload,
    bool importante = false,
  }) async =>
      mostrados.add(mensaje);

  @override
  Future<void> cancelarTodo() async => programados = [];
}

class _PushFalso implements ServicioPush {
  final StreamController<MensajePush> recibidosCtrl = StreamController<MensajePush>.broadcast();
  final StreamController<MensajePush> abiertosCtrl = StreamController<MensajePush>.broadcast();

  @override
  bool get disponible => true;

  @override
  String get plataforma => 'android';

  @override
  Future<String?> registrar() async => 'token-de-prueba-1234567890';

  @override
  String? get token => 'token-de-prueba-1234567890';

  @override
  Stream<String> get tokensNuevos => const Stream<String>.empty();

  @override
  Stream<MensajePush> get recibidos => recibidosCtrl.stream;

  @override
  Stream<MensajePush> get abiertos => abiertosCtrl.stream;
}

const PlanificadorRecordatorios _plan = PlanificadorRecordatorios();
final DateTime _ahora = DateTime(2026, 10, 16, 7, 0);

OcurrenciaToma _o(int hora, {String id = 't1', EstadoToma estado = EstadoToma.pendiente}) =>
    OcurrenciaToma(medicamentoId: 'm1', fecha: DateTime(2026, 10, 16, hora), tomaId: id, estado: estado);

void main() {
  group('Planificador de recordatorios', () {
    test('genera los avisos a la hora correcta', () {
      final r = _plan.planificar(ocurrencias: [_o(8)], preferencias: const PreferenciasNotificacion(), ahora: _ahora);
      final porMomento = {for (final x in r) x.momento: x.fecha};
      expect(porMomento[MomentoRecordatorio.antes], DateTime(2026, 10, 16, 7, 50));
      expect(porMomento[MomentoRecordatorio.hora], DateTime(2026, 10, 16, 8, 0));
      expect(porMomento[MomentoRecordatorio.pendiente], DateTime(2026, 10, 16, 8, 15));
      expect(porMomento[MomentoRecordatorio.segundo], DateTime(2026, 10, 16, 8, 30));
    });

    test('la anticipación y los recordatorios adicionales son configurables', () {
      const p = PreferenciasNotificacion(minutosAntes: 30, minutosPendiente: 20, minutosSegundo: 60);
      final r = _plan.planificar(ocurrencias: [_o(9)], preferencias: p, ahora: _ahora);
      final porMomento = {for (final x in r) x.momento: x.fecha};
      expect(porMomento[MomentoRecordatorio.antes], DateTime(2026, 10, 16, 8, 30));
      expect(porMomento[MomentoRecordatorio.pendiente], DateTime(2026, 10, 16, 9, 20));
      expect(porMomento[MomentoRecordatorio.segundo], DateTime(2026, 10, 16, 10, 0));
    });

    test('no se duplican (misma toma repetida o proyectada)', () {
      final r = _plan.planificar(
          ocurrencias: [_o(8), _o(8), _o(8)], preferencias: const PreferenciasNotificacion(), ahora: _ahora);
      expect(r.length, 4);
      expect(r.map((x) => x.idNumerico).toSet().length, 4);

      final med = MedicamentoBuilder()
          .conUsuario('u')
          .conNombre('Losartán')
          .conDosis(Dosis.desdeCampos('1', 'tableta'))
          .conHorario(const Horario(hora: 8, minuto: 0))
          .conFechaInicio(DateTime(2026, 10, 16, 8))
          .conFechaAlta(DateTime(2026, 10, 15))
          .construir();
      final ocurrencias = _plan.ocurrencias(
        medicamentos: [med],
        tomas: const [],
        ahora: _ahora,
        proximas: (_) => [DateTime(2026, 10, 16, 8), DateTime(2026, 10, 17, 8)],
      );
      expect(ocurrencias.length, 2);
    });

    test('se respetan las preferencias', () {
      expect(
        _plan.planificar(
            ocurrencias: [_o(8)], preferencias: const PreferenciasNotificacion(activas: false), ahora: _ahora),
        isEmpty,
      );
      expect(
        _plan.planificar(ocurrencias: [_o(8)], preferencias: const PreferenciasNotificacion(push: false), ahora: _ahora),
        isEmpty,
      );
      final sinPrevio = _plan.planificar(
          ocurrencias: [_o(8)], preferencias: const PreferenciasNotificacion(minutosAntes: 0), ahora: _ahora);
      expect(sinPrevio.any((x) => x.momento == MomentoRecordatorio.antes), isFalse);
      final sinPendientes = _plan.planificar(
          ocurrencias: [_o(8)], preferencias: const PreferenciasNotificacion(pendientes: false), ahora: _ahora);
      expect(sinPendientes.any((x) => x.tipo == TipoNotificacion.dosisPendiente), isFalse);
      final sinRecordatorio = _plan.planificar(
        ocurrencias: [_o(8)],
        preferencias: const PreferenciasNotificacion(tiposDesactivados: {TipoNotificacion.recordatorio}),
        ahora: _ahora,
      );
      expect(sinRecordatorio.every((x) => x.tipo == TipoNotificacion.dosisPendiente), isTrue);
    });

    test('las tomas ya registradas y los horarios pasados no generan avisos', () {
      final r = _plan.planificar(
        ocurrencias: [_o(8, estado: EstadoToma.tomada), _o(6, id: 't2')],
        preferencias: const PreferenciasNotificacion(),
        ahora: _ahora,
      );
      // De la toma de las 6:00 solo quedan los avisos futuros (pendiente 6:15 ya pasó; segundo 6:30 también).
      expect(r, isEmpty);
    });

    test('horario de silencio: los recordatorios llegan sin sonido, nunca se omiten', () {
      const p = PreferenciasNotificacion(
          silencio: true, silencioInicio: 22 * 60, silencioFin: 7 * 60 + 30, silenciarMedicamentos: true);
      expect(p.enSilencio(DateTime(2026, 10, 16, 23)), isTrue);
      expect(p.enSilencio(DateTime(2026, 10, 16, 7, 10)), isTrue);
      expect(p.enSilencio(DateTime(2026, 10, 16, 12)), isFalse);
      expect(p.finDelSilencio(DateTime(2026, 10, 16, 23)), DateTime(2026, 10, 17, 7, 30));
      final r = _plan.planificar(ocurrencias: [_o(8)], preferencias: p, ahora: _ahora);
      final antes = r.firstWhere((x) => x.momento == MomentoRecordatorio.antes); // 7:50, fuera del silencio
      expect(antes.silencioso, isFalse);
      final r2 = _plan.planificar(
          ocurrencias: [OcurrenciaToma(medicamentoId: 'm1', fecha: DateTime(2026, 10, 16, 23), tomaId: 't9')],
          preferencias: p,
          ahora: _ahora);
      expect(r2.firstWhere((x) => x.momento == MomentoRecordatorio.hora).silencioso, isTrue);
    });

    test('los textos son discretos y no dan indicaciones médicas', () {
      for (final m in MomentoRecordatorio.values) {
        final t = PlanificadorRecordatorios.mensajeDe(m, minutos: 10).toLowerCase();
        for (final prohibido in ['otra dosis', 'doble', 'dosis extra', 'aumenta', 'duplica', 'mg', 'losart']) {
          expect(t.contains(prohibido), isFalse, reason: '"$t" contiene "$prohibido"');
        }
      }
      for (final t in TipoNotificacion.values) {
        expect(t.textoDiscreto.toLowerCase().contains('mg'), isFalse);
      }
    });

    test('aviso de tratamiento por terminar (2 días antes)', () {
      final med = Medicamento(
        id: 'm2',
        usuarioId: 'u',
        nombre: 'Amoxicilina',
        dosis: const Dosis(cantidad: 1, unidad: 'cápsula'),
        horario: const Horario(hora: 8, minuto: 0),
        fechaAlta: DateTime(2026, 10, 10),
        fechaInicio: DateTime(2026, 10, 11, 8),
        duracionDias: 7, // termina el 18
      );
      final r = _plan.planificar(
          ocurrencias: const [], preferencias: const PreferenciasNotificacion(), ahora: _ahora, medicamentos: [med]);
      final fin = r.firstWhere((x) => x.momento == MomentoRecordatorio.finTratamiento);
      expect(fin.fecha, DateTime(2026, 10, 16, 9));
      expect(fin.mensaje.contains('Amoxicilina'), isFalse);
    });

    test('ids estables y validación de preferencias', () {
      expect(RecordatorioProgramado.idEstable('toma:a:hora'), RecordatorioProgramado.idEstable('toma:a:hora'));
      expect(RecordatorioProgramado.idEstable('toma:a:hora') == RecordatorioProgramado.idEstable('toma:b:hora'),
          isFalse);
      expect(const PreferenciasNotificacion(minutosPendiente: 30, minutosSegundo: 20).validar(), isNotNull);
      expect(const PreferenciasNotificacion(minutosAntes: 7).validar(), isNotNull);
      expect(const PreferenciasNotificacion().validar(), isNull);
    });
  });

  group('Notificaciones en la app', () {
    final ahora = DateTime(2026, 10, 16, 15, 0);

    Future<(AppState, MemoriaMediHoraRepository, _DispositivoFalso, _PushFalso)> preparar() async {
      final repo = MemoriaMediHoraRepository();
      await sembrarDatosDemo(repo, ahora);
      final disp = _DispositivoFalso();
      final push = _PushFalso();
      final app = AppState(
        repo: repo,
        avisos: _SinAviso(),
        alertas: AlertaFalsa(),
        dispositivo: disp,
        push: push,
        reloj: () => ahora,
      );
      addTearDown(app.dispose);
      await app.iniciar();
      return (app, repo, disp, push);
    }

    Future<AppState> otra(MemoriaMediHoraRepository repo, String correo) async {
      final app = AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => ahora);
      addTearDown(app.dispose);
      expect(await app.iniciarSesion(correo, contrasenaDemo), isNull);
      return app;
    }

    test('al entrar se registra el dispositivo y al salir se quita', () async {
      final (app, repo, _, _) = await preparar();
      expect(await app.iniciarSesion(correoPacienteDemo, contrasenaDemo), isNull);
      await pumpEventQueue();
      expect(repo.dispositivos.keys, contains('token-de-prueba-1234567890'));
      await app.cerrarSesion();
      expect(repo.dispositivos, isEmpty);
    });

    test('programa recordatorios en el dispositivo y los quita al registrar la dosis', () async {
      final (app, repo, disp, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await pumpEventQueue();
      final plan = await app.reprogramarRecordatorios();
      expect(plan, isNotEmpty);
      expect(disp.programados.length, plan.length);
      // La Metformina de las 20:00 de hoy tiene aviso previo y a la hora.
      final hoy20 = DateTime(2026, 10, 16, 20);
      expect(plan.any((r) => r.momento == MomentoRecordatorio.hora && r.fecha == hoy20), isTrue);
      expect(plan.any((r) => r.momento == MomentoRecordatorio.antes && r.fecha == hoy20.subtract(const Duration(minutes: 10))),
          isTrue);

      final toma = app.tomasDe(ahora).firstWhere((d) => d.toma.fechaHoraProgramada == hoy20);
      await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista);
      final despues = await app.reprogramarRecordatorios();
      expect(despues.any((r) => r.tomaId == toma.toma.id), isFalse);
      expect(repo.toma(toma.toma.id)!.estado, EstadoToma.tomada);
    });

    test('las preferencias del usuario se respetan', () async {
      final (app, _, disp, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      expect(await app.guardarPreferencias(app.preferencias.copiarCon(minutosPendiente: 30, minutosSegundo: 20)),
          isNotNull);
      expect(await app.guardarPreferencias(app.preferencias.copiarCon(recordatorios: false)), isNull);
      expect(disp.programados.where((r) => r.tipo == TipoNotificacion.recordatorio), isEmpty);
      expect(app.preferencias.recordatorios, isFalse);
    });

    test('la configuración de una persona no afecta a otra', () async {
      final (app, repo, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await app.guardarPreferencias(app.preferencias.copiarCon(activas: false));
      final marta = await otra(repo, correoCuidadorDemo);
      expect(marta.preferencias.activas, isTrue);
    });

    test('un push recibido se marca como entregado y se muestra; al tocarlo abre su pantalla', () async {
      final (app, repo, disp, push) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await app.confirmarToma(app.tomasDe(ahora).first.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      final n = app.misNotificaciones.first;
      final aperturas = <String>[];
      app.aperturas.listen(aperturas.add);
      push.recibidosCtrl.add(MensajePush(notificacionId: n.id, tipo: 'sistema', titulo: 'MediHora', mensaje: 'Aviso'));
      await pumpEventQueue();
      expect(repo.entregadas, contains(n.id));
      expect(disp.mostrados, contains('Aviso'));
      push.abiertosCtrl.add(const MensajePush(tipo: 'logro', referenciaId: ''));
      await pumpEventQueue();
      expect(aperturas, contains('logro|'));
    });

    test('el contador baja al marcar como leída una por una', () async {
      final (app, _, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await app.reportarSeguimiento(TipoSolicitud.revision, 'Quiero revisar el horario de la noche');
      final toma = app.tomasDe(ahora).first;
      await app.confirmarToma(toma.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      final antes = app.notificacionesSinLeer;
      expect(antes, greaterThan(0));
      await app.marcarNotificacionesLeidas([app.misNotificaciones.firstWhere((n) => !n.leida).id]);
      expect(app.notificacionesSinLeer, antes - 1);
      expect(app.misNotificaciones.where((n) => n.leida).first.estado, EstadoNotificacion.leida);
    });

    test('los cuidadores solo reciben lo que el paciente autoriza', () async {
      final (app, repo, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      final marta = repo.cuidadoresDe('demo-rosa').firstWhere((c) => c.nombre == 'Marta');
      expect(marta.comparte(PermisoCuidador.dosisRegistradas), isFalse);

      final hoy = app.tomasDe(ahora);
      await app.confirmarToma(hoy.first.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      var cuentaMarta = await otra(repo, correoCuidadorDemo);
      expect(cuentaMarta.misNotificaciones.any((n) => n.clave.startsWith('dosis:')), isFalse);

      await app.guardarCuidador(marta.conPermisos({...marta.permisos, PermisoCuidador.dosisRegistradas}));
      // Mañana hay otra toma: la registramos con un reloj posterior.
      final manana = DateTime(2026, 10, 17, 8, 5);
      final app2 = AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => manana);
      addTearDown(app2.dispose);
      await app2.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await pumpEventQueue();
      final tomaManana = app2.tomasDe(manana).first;
      await app2.confirmarToma(tomaManana.toma.id, OrigenConfirmacion.lista);
      await pumpEventQueue();
      cuentaMarta = await otra(repo, correoCuidadorDemo);
      expect(cuentaMarta.misNotificaciones.any((n) => n.clave == 'dosis:${tomaManana.toma.id}'), isTrue);
    });

    test('incidencias y cambios de tratamiento llegan a la red autorizada', () async {
      final (app, repo, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      expect(await app.reportarSeguimiento(TipoSolicitud.incidencia, 'x'), isNotNull);
      expect(await app.reportarSeguimiento(TipoSolicitud.incidencia, 'Olvidé la medicina en un viaje'), isNull);
      final med = MedicamentoBuilder()
          .conUsuario('demo-rosa')
          .conNombre('Omeprazol')
          .conDosis(Dosis.desdeCampos('1', 'cápsula'))
          .conHorario(const Horario(hora: 9, minuto: 0))
          .conFechaAlta(ahora)
          .construir();
      await app.guardarMedicamento(med);
      await pumpEventQueue();
      final doctora = await otra(repo, correoProfesionalDemo);
      expect(doctora.misNotificaciones.any((n) => n.tipo == TipoNotificacion.incidencia), isTrue);
      expect(doctora.misNotificaciones.any((n) => n.tipo == TipoNotificacion.tratamiento), isTrue);
      expect(doctora.solicitudesDe('demo-rosa').length, 1);
      final marta = await otra(repo, correoCuidadorDemo);
      expect(marta.misNotificaciones.any((n) => n.tipo == TipoNotificacion.incidencia), isTrue);
      // El cambio de tratamiento no se comparte con la cuidadora (no es del tipo autorizado).
      expect(marta.misNotificaciones.any((n) => n.tipo == TipoNotificacion.tratamiento), isFalse);
    });

    test('notificaciones motivacionales y respeto del tipo desactivado', () async {
      final (app, _, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      final hoy = app.tomasDe(ahora);
      for (final d in hoy) {
        await app.confirmarToma(d.toma.id, OrigenConfirmacion.lista);
      }
      await pumpEventQueue();
      expect(app.misNotificaciones.any((n) => n.mensaje == 'Has completado tus medicamentos de hoy.'), isTrue);
      final confirmacion = app.misNotificaciones.firstWhere((n) => n.tipo == TipoNotificacion.confirmacion);
      expect(confirmacion.mensaje, contains('puntos'));

      final (app2, _, _, _) = await preparar();
      await app2.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      await app2.guardarPreferencias(app2.preferencias.copiarCon(recompensas: false));
      for (final d in app2.tomasDe(ahora)) {
        await app2.confirmarToma(d.toma.id, OrigenConfirmacion.lista);
      }
      await pumpEventQueue();
      expect(app2.misNotificaciones.any((n) => n.tipo == TipoNotificacion.avance), isFalse);
    });

    test('al conceder permiso el servidor deja de duplicar recordatorios por push', () async {
      final (app, _, _, _) = await preparar();
      await app.iniciarSesion(correoPacienteDemo, contrasenaDemo);
      expect(app.preferencias.recordatoriosEnDispositivo, isFalse);
      expect(await app.activarNotificacionesDelDispositivo(), isTrue);
      expect(app.preferencias.recordatoriosEnDispositivo, isTrue);
    });
  });
}
