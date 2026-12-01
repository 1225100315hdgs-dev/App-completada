import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/datos_demo.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/builders/medicamento_builder.dart';
import 'package:medihora/domain/entities/cuidador.dart';
import 'package:medihora/domain/entities/notificacion.dart';
import 'package:medihora/domain/entities/propuesta_cambio.dart';
import 'package:medihora/domain/entities/registro_salud.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/entities/usuario.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/services/exportador_csv.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/horario.dart';
import 'package:medihora/domain/value_objects/reporte_salud.dart';
import 'package:medihora/domain/value_objects/rol.dart';
import 'package:medihora/domain/value_objects/semaforo.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

/// Funciones nuevas de la versión 2.3 para cada tipo de usuario.

class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

final DateTime _ahora = DateTime(2026, 10, 16, 15, 0);

late MemoriaMediHoraRepository _repo;

Future<AppState> _entrar(String correo, {DateTime? reloj}) async {
  final app = AppState(repo: _repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => reloj ?? _ahora);
  addTearDown(app.dispose);
  await app.iniciar();
  expect(await app.iniciarSesion(correo, contrasenaDemo), isNull);
  return app;
}

Future<void> _sembrar() async {
  _repo = MemoriaMediHoraRepository();
  await sembrarDatosDemo(_repo, _ahora);
}

void main() {
  group('Altas y vínculos', () {
    test('el profesional recibe aviso cuando un paciente lo autoriza', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      final previo = rosa.misProfesionales.firstWhere((v) => v.correoProfesional.valor == correoProfesionalDemo);
      await rosa.revocarProfesional(previo.id);
      expect(await rosa.agregarProfesional(correo: correoProfesionalDemo), isNull);
      await pumpEventQueue();
      final doctora = await _entrar(correoProfesionalDemo);
      final avisos = doctora.misNotificaciones.where((n) => n.titulo == 'Nuevo paciente').toList();
      expect(avisos.length, 1);
      expect(avisos.single.mensaje, contains(rosa.usuario!.nombre));
      expect(avisos.single.referenciaId, rosa.usuario!.id);
    });

    test('el administrador distingue las cuentas nuevas', () async {
      await _sembrar();
      final admin = await _entrar(correoAdminDemo);
      final u = admin.usuarios.first;
      expect(admin.esCuentaNueva(u.copiarConConsentimiento(_ahora.subtract(const Duration(days: 2)))), isTrue);
      expect(admin.esCuentaNueva(u.copiarConConsentimiento(_ahora.subtract(const Duration(days: 10)))), isFalse);
    });
  });

  group('Paciente', () {
    test('una medicina que empieza mañana aparece en "Próximamente"', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      // Son las 3:00 p.m.; se agrega una medicina de una vez al día a las 8:00 a.m.
      const horario = Horario(hora: 8, minuto: 0);
      final med = MedicamentoBuilder()
          .conUsuario(rosa.usuario!.id)
          .conNombre('Paracetamol')
          .conDosis(Dosis.desdeCampos('1', 'tableta'))
          .conHorario(horario)
          .conFechaInicio(horario.proximaDesde(_ahora))
          .conDuracionDias(3)
          .conFechaAlta(_ahora)
          .construir();
      await rosa.guardarMedicamento(med);
      expect(rosa.tomasDe(_ahora).where((d) => d.medicamento.id == med.id), isEmpty);
      final p = rosa.proximasProgramadas.where((x) => x.medicamento.id == med.id).toList();
      expect(p.length, 1);
      expect(p.single.cuando, DateTime(2026, 10, 17, 8, 0));
    });

    test('avisa cuando un medicamento está por acabarse y arma la lista de farmacia', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      final m = rosa.medicamentos.first;
      await rosa.reabastecerMedicamento(m.id, 2); // 2 tabletas = 2 días o menos
      expect(rosa.porAcabarse.map((x) => x.medicamento.id), contains(m.id));
      expect(rosa.textoListaFarmacia, contains(m.nombre));
      // La revisión periódica crea el aviso una sola vez por día.
      await rosa.revisarAhora();
      await pumpEventQueue();
      final avisos = rosa.misNotificaciones.where((n) => n.tipo == TipoNotificacion.existencias).toList();
      expect(avisos.length, 1);
      await rosa.revisarAhora();
      await pumpEventQueue();
      expect(rosa.misNotificaciones.where((n) => n.tipo == TipoNotificacion.existencias).length, 1);
      // Con existencias suficientes deja de avisar.
      await rosa.reabastecerMedicamento(m.id, 60);
      expect(rosa.porAcabarse.map((x) => x.medicamento.id), isNot(contains(m.id)));
    });

    test('citas: se validan, se listan y recuerdan', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      expect(await rosa.guardarCita(fecha: _ahora.subtract(const Duration(hours: 1)), motivo: 'Control'),
          isNotNull); // en el pasado
      expect(await rosa.guardarCita(fecha: _ahora.add(const Duration(days: 3)), motivo: ''), isNotNull);
      expect(
          await rosa.guardarCita(
              fecha: _ahora.add(const Duration(hours: 20)), motivo: 'Control de presión', lugar: 'Clínica 12'),
          isNull);
      expect(rosa.proximasCitas.length, 1);
      await rosa.revisarAhora();
      await pumpEventQueue();
      expect(rosa.misNotificaciones.any((n) => n.tipo == TipoNotificacion.cita), isTrue);
      // La cuidadora no puede crear citas de Rosa.
      final marta = await _entrar(correoCuidadorDemo);
      expect(await marta.guardarCita(fecha: _ahora.add(const Duration(days: 1)), motivo: 'Algo'), isNotNull);
    });

    test('diario de salud: validación y quién lo ve', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      expect(await rosa.guardarRegistroSalud(tipo: TipoRegistroSalud.presion, valor: 120), isNotNull);
      expect(await rosa.guardarRegistroSalud(tipo: TipoRegistroSalud.presion, valor: 80, valor2: 120), isNotNull);
      expect(await rosa.guardarRegistroSalud(tipo: TipoRegistroSalud.glucosa, valor: 5000), isNotNull);
      expect(await rosa.guardarRegistroSalud(tipo: TipoRegistroSalud.presion, valor: 125, valor2: 82), isNull);
      expect(
          await rosa.guardarRegistroSalud(
              tipo: TipoRegistroSalud.efectoSecundario, descripcion: 'Mareo fuerte', intensidad: 4),
          isNull);
      expect(rosa.registrosSalud().length, 2);
      expect(rosa.registrosSalud().firstWhere((r) => r.tipo == TipoRegistroSalud.presion).valorTexto, '125/82 mmHg');

      // La doctora vinculada lo ve y recibió aviso del efecto fuerte; la cuidadora no lo ve.
      final elena = await _entrar(correoProfesionalDemo);
      expect(elena.registrosSalud('demo-rosa').length, 2);
      expect(elena.misNotificaciones.any((n) => n.clave.startsWith('salud:')), isTrue);
      final marta = await _entrar(correoCuidadorDemo);
      expect(marta.registrosSalud('demo-rosa'), isEmpty);
    });

    test('modo fácil y teléfono se guardan', () async {
      await _sembrar();
      final rosa = await _entrar(correoPacienteDemo);
      expect(await rosa.guardarPreferencias(rosa.preferencias.copiarCon(modoFacil: true, escalaTexto: 1.3, leerEnVoz: true)),
          isNull);
      expect(rosa.preferencias.escalaEfectiva, 1.3);
      expect(await rosa.guardarPreferencias(rosa.preferencias.copiarCon(escalaTexto: 3)), isNotNull);
      expect(await rosa.actualizarTelefono('55 1234'), isNotNull);
      expect(await rosa.actualizarTelefono('55 1234 5678'), isNull);
      expect(rosa.usuario!.telefono, '5512345678');
      expect(rosa.proximaTomaPendiente, isNotNull);
    });
  });

  group('Cuidador', () {
    test('registra la dosis solo con permiso del paciente', () async {
      await _sembrar();
      await _entrar(correoPacienteDemo); // al abrir su app se crean las dosis del día
      final marta = await _entrar(correoCuidadorDemo);
      final pendiente = marta.tomasHoyDePaciente('demo-rosa').firstWhere((d) => d.toma.estado == EstadoToma.pendiente);
      expect(marta.puedeRegistrarTomasDe('demo-rosa'), isFalse);
      expect(await marta.registrarTomaComoCuidador(pendiente.toma.id), isNotNull);

      final rosa = await _entrar(correoPacienteDemo);
      final c = rosa.cuidadores.firstWhere((c) => c.nombre == 'Marta');
      await rosa.guardarCuidador(c.conPermisos({...c.permisos, PermisoCuidador.registrarTomas}));

      final marta2 = await _entrar(correoCuidadorDemo, reloj: DateTime(2026, 10, 16, 20, 5));
      expect(marta2.puedeRegistrarTomasDe('demo-rosa'), isTrue);
      expect(await marta2.registrarTomaComoCuidador(pendiente.toma.id), isNull);
      final t = _repo.toma(pendiente.toma.id)!;
      expect(t.estado, EstadoToma.tomada);
      expect(t.origenConfirmacion, OrigenConfirmacion.cuidador);
      expect(await marta2.registrarTomaComoCuidador(pendiente.toma.id), isNotNull); // ya registrada
      final rosa2 = await _entrar(correoPacienteDemo, reloj: DateTime(2026, 10, 16, 20, 6));
      expect(rosa2.misNotificaciones.any((n) => n.clave == 'cuidador:${pendiente.toma.id}'), isTrue);
    });

    test('semáforo y notas compartidas', () async {
      await _sembrar();
      final marta = await _entrar(correoCuidadorDemo);
      expect(EstadoSemaforo.values, contains(marta.semaforoDe('demo-rosa')));
      expect(marta.pacientesPorSemaforo.first.id, 'demo-rosa');
      expect(await marta.agregarNotaCuidado('demo-rosa', 'Hoy le tocó a Luis, la tomó con la cena.'), isNull);
      expect(await marta.agregarNotaCuidado('demo-rosa', ' '), isNotNull);
      final rosa = await _entrar(correoPacienteDemo);
      expect(rosa.notasCuidado('demo-rosa').single.autorNombre, contains('Marta'));
      // El profesional no ve las notas del cuidado.
      final elena = await _entrar(correoProfesionalDemo);
      expect(elena.notasCuidado('demo-rosa'), isEmpty);
      expect(await elena.agregarNotaCuidado('demo-rosa', 'Hola'), isNotNull);
    });
  });

  group('Profesional', () {
    test('lista por riesgo y PDF del paciente vinculado', () async {
      await _sembrar();
      final elena = await _entrar(correoProfesionalDemo);
      expect(elena.pacientesPorRiesgo.map((u) => u.id), contains('demo-rosa'));
      expect(NivelRiesgo.values, contains(elena.riesgoDe('demo-rosa')));
      final r = elena.reporteDeSalud(const OpcionesReporte(), 'demo-rosa');
      expect(r, isNotNull);
      expect(r!.paciente.nombre, 'Rosa');
      // Una cuidadora no puede sacar el reporte de otra persona.
      final marta = await _entrar(correoCuidadorDemo);
      expect(marta.reporteDeSalud(const OpcionesReporte(), 'demo-rosa'), isNull);
    });

    test('propuesta: nada cambia hasta que el paciente acepta', () async {
      await _sembrar();
      final elena = await _entrar(correoProfesionalDemo);
      final med = elena.medicamentosDePaciente('demo-rosa').firstWhere((m) => m.activo);
      expect(
          await elena.proponerCambio(
              pacienteId: 'demo-rosa', medicamentoId: med.id, tipo: TipoPropuesta.horario, motivo: 'x', hora: 9, minuto: 0),
          isNotNull); // motivo muy corto
      expect(
          await elena.proponerCambio(
              pacienteId: 'demo-rosa',
              medicamentoId: med.id,
              tipo: TipoPropuesta.horario,
              motivo: 'Tomarlo con el desayuno',
              hora: 9,
              minuto: 30),
          isNull);
      expect(_repo.medicamento(med.id)!.horario.hora, med.horario.hora); // sin cambios todavía

      final rosa = await _entrar(correoPacienteDemo);
      final p = rosa.misPropuestasPendientes.single;
      expect(rosa.misNotificaciones.any((n) => n.tipo == TipoNotificacion.propuesta), isTrue);
      expect(await rosa.responderPropuesta(p.id, acepta: true), isNull);
      final despues = _repo.medicamento(med.id)!;
      expect(despues.horario.hora, 9);
      expect(despues.horario.minuto, 30);
      expect(rosa.misPropuestasPendientes, isEmpty);
      expect(await rosa.responderPropuesta(p.id, acepta: true), isNotNull); // ya respondida

      // Rechazar no cambia nada.
      await elena.proponerCambio(
          pacienteId: 'demo-rosa', medicamentoId: med.id, tipo: TipoPropuesta.suspender, motivo: 'Ya no es necesario');
      final p2 = rosa.misPropuestasPendientes.single;
      await rosa.responderPropuesta(p2.id, acepta: false);
      expect(_repo.medicamento(med.id)!.activo, isTrue);
      final elena2 = await _entrar(correoProfesionalDemo);
      expect(elena2.misNotificaciones.where((n) => n.tipo == TipoNotificacion.propuesta).length, 2);
    });

    test('si el administrador exige verificación, sin cédula verificada no ve pacientes', () async {
      await _sembrar();
      final admin = await _entrar(correoAdminDemo);
      await admin.guardarConfiguracion(admin.configuracion.copiarCon(exigirVerificacion: true));
      final elena = await _entrar(correoProfesionalDemo);
      expect(elena.pacientesAutorizados, isEmpty);
      expect(elena.puedeVerPaciente('demo-rosa'), isFalse);
      expect(await elena.guardarDatosProfesional(cedula: '12'), isNotNull);
      expect(await elena.guardarDatosProfesional(cedula: '1234567', especialidad: 'Medicina familiar'), isNull);

      final admin2 = await _entrar(correoAdminDemo);
      expect(admin2.profesionalesRegistrados.first.verificacion.tieneCedula, isTrue);
      expect(await admin2.verificarProfesional(elena.usuario!.id), isNull);
      final elena2 = await _entrar(correoProfesionalDemo);
      expect(elena2.puedeVerPaciente('demo-rosa'), isTrue);
      // Cambiar la cédula quita la verificación.
      await elena2.guardarDatosProfesional(cedula: '7654321');
      expect(elena2.miVerificacion!.verificada, isFalse);
      // Solo el administrador verifica.
      expect(await elena2.verificarProfesional(elena2.usuario!.id), isNotNull);
    });
  });

  group('Administrador', () {
    test('anuncios llegan solo a los roles elegidos', () async {
      await _sembrar();
      final admin = await _entrar(correoAdminDemo);
      final (error, n) = await admin.publicarAnuncio('Mantenimiento', 'El sábado de 1 a 3 a.m.', {RolUsuario.paciente});
      expect(error, isNull);
      expect(n, greaterThan(0));
      expect(admin.anuncios.single.destinatarios, n);
      final rosa = await _entrar(correoPacienteDemo);
      expect(rosa.misNotificaciones.any((x) => x.tipo == TipoNotificacion.anuncio), isTrue);
      final marta = await _entrar(correoCuidadorDemo);
      expect(marta.misNotificaciones.any((x) => x.tipo == TipoNotificacion.anuncio), isFalse);
      final (e2, _) = await rosa.publicarAnuncio('Hola', 'Mensaje de prueba', {RolUsuario.paciente});
      expect(e2, isNotNull);
    });

    test('estadísticas y exportación a Excel (CSV)', () async {
      await _sembrar();
      final admin = await _entrar(correoAdminDemo);
      expect(admin.usuariosPorRol[RolUsuario.paciente], greaterThan(0));
      final stats = await admin.estadisticasNotificaciones();
      expect(stats.keys, contains('leida'));
      final csv = admin.exportarCsv('usuarios')!;
      expect(csv.nombre.endsWith('.csv'), isTrue);
      expect(csv.bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final texto = utf8.decode(csv.bytes.sublist(3));
      expect(texto.split('\n').first, 'Nombre,Correo,Tipo de cuenta,Activa,Cédula verificada');
      expect(admin.exportarCsv('bitacora'), isNotNull);
      expect(admin.exportarCsv('cumplimiento'), isNotNull);
      final rosa = await _entrar(correoPacienteDemo);
      expect(rosa.exportarCsv('usuarios'), isNull);
    });

    test('el CSV escapa comas, comillas y fórmulas', () {
      final t = ExportadorCsv.texto(['a', 'b'], [
        ['x, y', 'dijo "hola"'],
        ['=1+1', null],
      ]);
      final lineas = t.trim().split('\n');
      expect(lineas[1], '"x, y","dijo ""hola"""');
      expect(lineas[2], "'=1+1,");
    });
  });
}

extension on Usuario {
  Usuario copiarConConsentimiento(DateTime f) => Usuario(
        id: id,
        nombre: nombre,
        edad: edad,
        correo: correo,
        contrasenaHash: contrasenaHash,
        rol: rol,
        consentimientoEn: f,
      );
}
