import 'dart:async';
import 'dart:convert';
// Lo exporta foundation en Flutter; se importa explícito para las pruebas sin Flutter.
// ignore: unnecessary_import
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../core/fechas.dart';
import '../core/ids.dart';
import '../core/reloj.dart';
import '../core/errores.dart';
import '../domain/entities/anuncio.dart';
import '../domain/entities/cita_medica.dart';
import '../domain/entities/nota_cuidado.dart';
import '../domain/entities/propuesta_cambio.dart';
import '../domain/entities/registro_salud.dart';
import '../domain/entities/verificacion_profesional.dart';
import '../domain/services/exportador_csv.dart';
import '../domain/value_objects/dosis.dart';
import '../domain/value_objects/horario.dart';
import '../domain/value_objects/semaforo.dart';
import '../domain/entities/alerta_cuidador.dart';
import '../domain/entities/alerta_detalle.dart';
import '../domain/entities/consumo_agua.dart';
import '../data/auth/auth_local.dart';
import '../domain/entities/cuidador.dart';
import '../domain/entities/evento_bitacora.dart';
import '../domain/entities/gamificacion.dart';
import '../domain/entities/medicamento.dart';
import '../domain/entities/medicamento_catalogo.dart';
import '../domain/entities/notificacion.dart';
import '../domain/entities/observacion.dart';
import '../domain/entities/recordatorio.dart';
import '../domain/entities/registro_comida.dart';
import '../domain/entities/toma_detalle.dart';
import '../domain/entities/usuario.dart';
import '../domain/entities/solicitud_seguimiento.dart';
import '../domain/entities/vinculo_profesional.dart';
import '../domain/repositories/medihora_repository.dart';
import '../domain/services/alerta_service.dart';
import '../domain/services/auth_service.dart';
import '../domain/services/aviso_service.dart';
import '../domain/services/gamificacion_service.dart';
import '../domain/services/notificador_dispositivo.dart';
import '../domain/services/planificador_recordatorios.dart';
import '../domain/services/servicio_push.dart';
import '../domain/services/reporte_semanal.dart';
import '../domain/services/seguimiento_service.dart';
import '../domain/value_objects/ajustes_avisos.dart';
import '../domain/value_objects/configuracion_sistema.dart';
import '../domain/value_objects/contacto.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/logro.dart';
import '../domain/value_objects/permisos.dart';
import '../domain/value_objects/preferencias_notificacion.dart';
import '../domain/value_objects/racha.dart';
import '../domain/value_objects/reporte_salud.dart';
import '../domain/value_objects/resumen_admin.dart';
import '../domain/value_objects/resumen_agua.dart';
import '../domain/value_objects/resumen_comidas.dart';
import '../domain/value_objects/resumen_diario.dart';
import '../domain/value_objects/rol.dart';

/// Patrón Observer: es un ChangeNotifier. Cuando una toma cambia (se toma, se
/// pospone, se omite) avisa a todas las pantallas interesadas y se actualizan solas.
///
/// También recibe sus dependencias por el constructor (inyección de dependencias),
/// por eso se puede probar con un repositorio en memoria.
class AppState extends ChangeNotifier {
  /// Crea [AppState] con los datos indicados.
  AppState({
    required this.repo,
    required AvisoService avisos,
    required AlertaService alertas,
    AuthService? auth,
    NotificadorDispositivo? dispositivo,
    ServicioPush? push,
    Reloj? reloj,
    Duration tiempoLimite = const Duration(minutes: 30),
    Duration intervalo = const Duration(seconds: 15),
  })  : auth = auth ?? AuthLocal(repo),
        dispositivo = dispositivo ?? const NotificadorNulo(),
        push = push ?? const PushNulo(),
        _avisos = avisos,
        _reloj = reloj ?? relojSistema,
        _intervalo = intervalo,
        seguimiento = SeguimientoService(
          repo: repo,
          alertas: alertas,
          tiempoLimite: tiempoLimite,
        );

  /// Repositorio de datos que se usa.
  final MediHoraRepository repo;
  /// Auth de [AppState].
  final AuthService auth;

  /// Recordatorios programados en el teléfono (funcionan con la app cerrada).
  final NotificadorDispositivo dispositivo;

  /// Notificaciones push (Firebase Cloud Messaging / Web Push).
  final ServicioPush push;
  final PlanificadorRecordatorios _planificador = const PlanificadorRecordatorios();
  Timer? _timerProgramacion;
  final List<StreamSubscription<Object?>> _subsPush = [];
  final StreamController<String> _aperturas = StreamController<String>.broadcast();

  /// "tipo|referencia" de una notificación que la persona tocó (push o aviso local).
  Stream<String> get aperturas => _aperturas.stream;

  /// Último plan programado en el dispositivo (para mostrarlo y para pruebas).
  List<RecordatorioProgramado> _planActual = const [];
  /// Recordatorios programados de [AppState].
  List<RecordatorioProgramado> get recordatoriosProgramados => _planActual;
  /// Seguimiento de [AppState].
  final SeguimientoService seguimiento;
  final GamificacionService _gamificacion = const GamificacionService();
  final AvisoService _avisos;
  final Reloj _reloj;
  final Duration _intervalo;

  Usuario? _usuario;
  Timer? _timer;
  String? _avisoActivoTomaId;
  bool _ocupado = false;
  bool _listoParaAvisos = false;
  StreamSubscription<void>? _subCambios;
  StreamSubscription<EventoAuth>? _subAuth;

  /// Mensaje de conexión visible en la app (null si todo va bien).
  String? _errorConexion;
  /// Error conexión de [AppState].
  String? get errorConexion => _errorConexion;

  /// Supabase pidió poner una contraseña nueva (llegó del enlace del correo).
  bool _recuperandoContrasena = false;
  /// Indica si está recuperando contraseña.
  bool get recuperandoContrasena => _recuperandoContrasena;

  /// El último registro quedó esperando la confirmación del correo.
  String? _avisoRegistro;
  /// Aviso registro de [AppState].
  String? get avisoRegistro => _avisoRegistro;

  /// Logros recién desbloqueados que la interfaz celebra con una animación.
  final ValueNotifier<List<EstadoLogro>> celebraciones = ValueNotifier<List<EstadoLogro>>(const []);

  // Memoria del cálculo de progreso (se invalida con cada cambio).
  int _revision = 0;
  int _revisionProgreso = -1;
  ProgresoGamificacion _progresoCache = ProgresoGamificacion.vacio;
  final Map<String, (int, ProgresoGamificacion)> _progresoPacientes = {};

  @override
  void notifyListeners() {
    _revision++;
    super.notifyListeners();
    _programarPronto();
  }

  /// Indica si está modo remoto.
  bool get modoRemoto => repo.remoto;
  /// Indica si puede.
  bool puede(Permiso permiso) => tienePermiso(_usuario?.rol, permiso);

  /// Ahora de [AppState].
  DateTime get ahora => _reloj();
  /// Usuario de [AppState].
  Usuario? get usuario => _usuario;
  /// Indica si hay sesión.
  bool get haySesion => _usuario != null;
  /// Rol de [AppState].
  RolUsuario? get rol => _usuario?.rol;

  // ---------------- Arranque y sesión ----------------

  /// Carga los datos guardados y recupera la sesión si la había.
  Future<void> iniciar() async {
    try {
      await repo.inicializar();
      _usuario = await auth.sesionGuardada();
    } on ErrorDatos catch (e) {
      _errorConexion = e.mensaje;
    }
    _subCambios ??= repo.cambios.listen((_) {
      final u = _usuario;
      if (u != null) _usuario = repo.usuarioPorId(u.id) ?? u;
      _errorConexion = null;
      notifyListeners();
    });
    _subAuth ??= auth.eventos.listen((e) {
      if (e == EventoAuth.recuperarContrasena) {
        _recuperandoContrasena = true;
        notifyListeners();
      } else if (e == EventoAuth.sesionCerrada && _usuario != null && auth.remoto) {
        _detener();
        _usuario = null;
        notifyListeners();
      }
    });
    await _prepararNotificaciones();
    _arrancarSegunRol();
    notifyListeners();
  }

  /// Vuelve a leer los datos del servidor (botón "Reintentar" o al deslizar hacia abajo).
  Future<String?> recargarDatos() async {
    try {
      await repo.recargar();
      final u = _usuario;
      if (u != null) _usuario = repo.usuarioPorId(u.id) ?? u;
      _errorConexion = null;
      notifyListeners();
      return null;
    } on ErrorDatos catch (e) {
      _errorConexion = e.mensaje;
      notifyListeners();
      return e.mensaje;
    }
  }

  /// Lo llama el manejador global de errores cuando falla una operación con el servidor.
  void reportarError(ErrorDatos e) {
    _errorConexion = e.mensaje;
    notifyListeners();
  }

  /// Descarta error (operación de [AppState]).
  void descartarError() {
    if (_errorConexion == null) return;
    _errorConexion = null;
    notifyListeners();
  }

  /// Devuelve el mensaje de error, o null si todo salió bien.
  Future<String?> iniciarSesion(String correo, String contrasena) async {
    final c = Correo.tryParse(correo);
    if (c == null) return 'Escribe un correo válido.';
    if (contrasena.isEmpty) return 'Escribe tu contraseña.';
    final r = await auth.iniciarSesion(c, contrasena);
    final u = r.usuario;
    if (u == null) return r.error ?? r.mensaje ?? 'No se pudo iniciar sesión.';
    _usuario = u;
    _errorConexion = null;
    _evento('iniciar_sesion', 'usuario', u.id);
    _arrancarSegunRol();
    notifyListeners();
    unawaited(_registrarDispositivo());
    return null;
  }

  /// RN-02: correo válido y único. Devuelve el mensaje de error, o null si salió bien.
  /// Si el servidor pide confirmar el correo, devuelve null y deja [avisoRegistro].
  Future<String?> registrar({
    required String nombre,
    String edad = '',
    DateTime? fechaNacimiento,
    required String correo,
    required String contrasena,
    RolUsuario rol = RolUsuario.paciente,
    bool consentimiento = false,
  }) async {
    _avisoRegistro = null;
    final n = nombre.trim();
    if (n.isEmpty) return 'Escribe tu nombre.';
    if (n.length > 80) return 'Escribe un nombre más corto.';
    final int? e;
    if (fechaNacimiento != null) {
      if (fechaNacimiento.isAfter(_reloj())) return 'La fecha de nacimiento no puede ser futura.';
      e = edadEn(fechaNacimiento, _reloj());
    } else {
      e = int.tryParse(edad.trim());
    }
    if (e == null || e < 1 || e > 120) {
      return fechaNacimiento != null
          ? 'Revisa tu fecha de nacimiento.'
          : 'Escribe una edad válida.';
    }
    final c = Correo.tryParse(correo);
    if (c == null) return 'Escribe un correo válido.';
    final errorClave = validarContrasenaNueva(contrasena);
    if (errorClave != null) return errorClave;
    if (rol == RolUsuario.admin) return 'El rol de administrador solo lo asigna otro administrador.';
    if (!consentimiento) {
      return 'Para crear tu cuenta debes aceptar el tratamiento de tus datos personales y de salud.';
    }

    final r = await auth.registrar(
      DatosRegistro(
        nombre: n,
        edad: e,
        correo: c,
        rol: rol,
        consentimientoEn: _reloj(),
        zonaHoraria: etiquetaZona(_reloj()),
        fechaNacimiento: fechaNacimiento,
      ),
      contrasena,
    );
    if (r.mensaje != null) {
      _avisoRegistro = r.mensaje;
      notifyListeners();
      return null;
    }
    final u = r.usuario;
    if (u == null) return r.error ?? 'No se pudo crear la cuenta.';
    _usuario = u;
    _evento('registrar', 'usuario', u.id, rol.name);
    _notificar(u.id, TipoNotificacion.sistema, 'Bienvenida a MediHora',
        'Tu cuenta está lista. Aquí verás tus avisos importantes.', 'bienvenida');
    _arrancarSegunRol();
    notifyListeners();
    unawaited(_registrarDispositivo());
    return null;
  }

  /// Cierra la sesión actual.
  Future<void> cerrarSesion() async {
    final u = _usuario;
    if (u != null) _evento('cerrar_sesion', 'usuario', u.id);
    final token = push.token;
    if (token != null) await repo.quitarDispositivo(token);
    await dispositivo.cancelarTodo();
    _planActual = const [];
    _detener();
    _usuario = null;
    await auth.cerrarSesion();
    notifyListeners();
  }

  void _detener() {
    _timer?.cancel();
    _timer = null;
    _avisoActivoTomaId = null;
    _progresoPacientes.clear();
    _revisionProgreso = -1;
  }

  /// Solo el paciente tiene tomas que vigilar; los otros tipos de usuario no necesitan el reloj.
  void _arrancarSegunRol() {
    _timer?.cancel();
    _timer = null;
    if (_usuario?.rol == RolUsuario.paciente) _arrancarSeguimiento();
  }

  // ---------------- Medicamentos ----------------

  /// Medicamentos de [AppState].
  List<Medicamento> get medicamentos {
    final u = _usuario;
    return u == null ? const <Medicamento>[] : repo.medicamentosDe(u.id);
  }

  /// Guarda el medicamento, programa sus tomas y devuelve cuándo será la primera.
  Future<DateTime> guardarMedicamento(Medicamento medicamento) async {
    await repo.guardarMedicamento(medicamento);
    final ahora = _reloj();
    await seguimiento.generarTomas(medicamento.usuarioId, ahora);
    _evento('crear', 'medicamento', medicamento.id);
    _avisarRed(medicamento.usuarioId, TipoNotificacion.tratamiento, 'Tratamiento actualizado',
        'Se registró un nuevo medicamento en el tratamiento.', 'tratamiento:${medicamento.id}:alta',
        profesionales: true, referenciaId: medicamento.usuarioId);
    notifyListeners();
    return seguimiento.proximaToma(medicamento, ahora);
  }

  /// Elimina medicamento (operación de [AppState]).
  Future<void> eliminarMedicamento(String id) async {
    if (medicamentoPorId(id) == null) return;
    await repo.eliminarMedicamento(id);
    _evento('eliminar', 'medicamento', id);
    notifyListeners();
  }

  /// Devuelve medicamento por id.
  Medicamento? medicamentoPorId(String id) {
    final u = _usuario;
    final m = repo.medicamento(id);
    return (u == null || m == null || m.usuarioId != u.id) ? null : m;
  }

  /// Edita un medicamento: las tomas futuras sin confirmar se vuelven a programar
  /// con el horario nuevo; las tomas con historial se conservan.
  Future<DateTime?> actualizarMedicamento(Medicamento medicamento) async {
    final actual = medicamentoPorId(medicamento.id);
    if (actual == null) return null;
    final ahora = _reloj();
    await seguimiento.quitarTomasFuturas(medicamento.id, ahora);
    await repo.guardarMedicamento(medicamento.copiarCon(activo: actual.activo));
    await seguimiento.generarTomas(medicamento.usuarioId, ahora);
    _evento('editar', 'medicamento', medicamento.id);
    _avisarRed(medicamento.usuarioId, TipoNotificacion.tratamiento, 'Tratamiento actualizado',
        'Se modificó un medicamento del tratamiento.',
        'tratamiento:${medicamento.id}:editado:${ahora.millisecondsSinceEpoch}',
        profesionales: true, referenciaId: medicamento.usuarioId);
    notifyListeners();
    return seguimiento.proximaToma(medicamento, ahora);
  }

  /// Desactiva en lugar de borrar: el historial de tomas se conserva.
  Future<bool> desactivarMedicamento(String id) async {
    final m = medicamentoPorId(id);
    if (m == null) return false;
    await repo.guardarMedicamento(m.copiarCon(activo: false));
    await seguimiento.quitarTomasFuturas(id, _reloj());
    _evento('desactivar', 'medicamento', id);
    notifyListeners();
    return true;
  }

  /// Reactiva medicamento (operación de [AppState]).
  Future<bool> reactivarMedicamento(String id) async {
    final m = medicamentoPorId(id);
    if (m == null) return false;
    await repo.guardarMedicamento(m.copiarCon(activo: true));
    await seguimiento.generarTomas(m.usuarioId, _reloj());
    notifyListeners();
    return true;
  }

  /// Las próximas tomas programadas de un medicamento activo.
  List<DateTime> proximasTomas(Medicamento m, {int cantidad = 3}) =>
      seguimiento.proximasTomas(m, _reloj(), cantidad: cantidad);

  /// La siguiente toma de cada medicina activa que todavía no está en la agenda
  /// (por ejemplo, una medicina que empieza mañana). Ordenadas por hora.
  List<({Medicamento medicamento, DateTime cuando})> get proximasProgramadas {
    final u = _usuario;
    if (u == null) return const [];
    final ahora = _reloj();
    final generadas = {
      for (final t in repo.tomasDe(u.id)) '${t.medicamentoId}|${t.fechaHoraProgramada.millisecondsSinceEpoch}',
    };
    final lista = <({Medicamento medicamento, DateTime cuando})>[];
    for (final m in repo.medicamentosDe(u.id).where((m) => m.activo)) {
      for (final f in proximasTomas(m, cantidad: 3)) {
        if (!f.isAfter(ahora)) continue;
        if (generadas.contains('${m.id}|${f.millisecondsSinceEpoch}')) continue;
        lista.add((medicamento: m, cuando: f));
        break;
      }
    }
    lista.sort((a, b) => a.cuando.compareTo(b.cuando));
    return lista;
  }

  /// Todas las tomas de esta persona (de la más reciente a la más antigua),
  /// incluidas las de medicamentos desactivados.
  List<TomaDetalle> get todasMisTomas {
    final u = _usuario;
    if (u == null) return const <TomaDetalle>[];
    final lista = <TomaDetalle>[];
    for (final t in repo.tomasDe(u.id)) {
      final m = repo.medicamento(t.medicamentoId);
      if (m != null) lista.add(TomaDetalle(t, m));
    }
    lista.sort((a, b) =>
        b.toma.fechaHoraProgramada.compareTo(a.toma.fechaHoraProgramada));
    return lista;
  }

  /// Las tomas de un medicamento, de la más reciente a la más antigua.
  List<TomaDetalle> tomasDeMedicamento(String medicamentoId) =>
      todasMisTomas.where((d) => d.medicamento.id == medicamentoId).toList();

  // ---------------- Cuidadores ----------------

  /// Cuidadores de [AppState].
  List<Cuidador> get cuidadores {
    final u = _usuario;
    return u == null ? const <Cuidador>[] : repo.cuidadoresDe(u.id);
  }

  /// Guarda cuidador (operación de [AppState]).
  Future<void> guardarCuidador(Cuidador cuidador) async {
    final u = _usuario;
    if (u == null || cuidador.usuarioId != u.id) return;
    await repo.guardarCuidador(cuidador);
    _evento('guardar', 'cuidador', cuidador.id);
    notifyListeners();
  }

  /// Elimina cuidador (operación de [AppState]).
  Future<void> eliminarCuidador(String id) async {
    final u = _usuario;
    final c = repo.cuidador(id);
    if (u == null || c == null || c.usuarioId != u.id) return;
    await repo.eliminarCuidador(id);
    _evento('revocar', 'cuidador', id);
    notifyListeners();
  }

  /// Código de 4 dígitos para verificar un contacto. En esta versión el envío es
  /// simulado: la app muestra el código en pantalla en lugar de mandarlo por SMS o correo.
  String nuevoCodigoVerificacion() {
    final n = 1000 + (_reloj().microsecondsSinceEpoch % 9000);
    return n.toString();
  }

  // ---------------- Tomas ----------------

  /// Las tomas de un día, ordenadas por hora.
  List<TomaDetalle> tomasDe(DateTime dia) {
    final u = _usuario;
    if (u == null) return const <TomaDetalle>[];
    final lista = <TomaDetalle>[];
    for (final t in repo.tomasDe(u.id)) {
      if (!mismoDia(t.fechaHoraProgramada, dia)) continue;
      final m = repo.medicamento(t.medicamentoId);
      if (m != null) lista.add(TomaDetalle(t, m));
    }
    lista.sort((a, b) => a.toma.fechaHoraProgramada.compareTo(b.toma.fechaHoraProgramada));
    return lista;
  }

  /// RN-11 y RN-21: la misma operación sirve para la notificación y para la casilla de la lista.
  Future<bool> confirmarToma(String tomaId, OrigenConfirmacion origen) async {
    if (!_esTomaPropia(tomaId)) return false;
    final antes = _logrosDesbloqueados();
    final ok = await seguimiento.confirmarToma(tomaId, origen, _reloj());
    if (ok) {
      _evento('confirmar', 'toma', tomaId, origen.name);
      final u = _usuario!;
      final t = repo.toma(tomaId);
      final m = t == null ? null : repo.medicamento(t.medicamentoId);
      final puntos = t != null && GamificacionService.tomaATiempo(t)
          ? ReglasPuntos.dosis + ReglasPuntos.bonoATiempo
          : ReglasPuntos.dosis;
      _notificar(
          u.id,
          TipoNotificacion.confirmacion,
          'Dosis registrada',
          '${m == null ? 'Se registró tu dosis.' : 'Registraste ${m.nombre}.'}'
              '${gamificacionActiva ? ' Ganaste $puntos puntos.' : ' ¡Bien hecho!'}',
          'confirmacion:$tomaId',
          referenciaId: tomaId);
      _avisarCuidadores(u, PermisoCuidador.dosisRegistradas, TipoNotificacion.confirmacion,
          'Dosis registrada', '${u.nombre} registró una dosis.', 'dosis:$tomaId');
      final hoy = tomasDe(_reloj());
      if (hoy.isNotEmpty && hoy.every((d) => d.toma.estado == EstadoToma.tomada)) {
        final dia = _claveDia(_reloj());
        _notificar(u.id, TipoNotificacion.avance, '¡Excelente!',
            'Has completado tus medicamentos de hoy.', 'dia:$dia');
        _avisarCuidadores(u, PermisoCuidador.objetivoDiario, TipoNotificacion.avance,
            'Objetivo diario cumplido', '${u.nombre} completó sus tomas de hoy.', 'objetivo:${u.id}:$dia');
      }
    }
    notifyListeners();
    if (ok) _revisarAvances(antes);
    return ok;
  }

  /// La toma pertenece a la persona en sesión (nadie registra dosis de otro paciente).
  bool _esTomaPropia(String tomaId) {
    final u = _usuario;
    final t = repo.toma(tomaId);
    final m = t == null ? null : repo.medicamento(t.medicamentoId);
    return u != null && m != null && m.usuarioId == u.id;
  }

  /// La persona marca a mano una toma como omitida.
  Future<bool> omitirToma(String tomaId) async {
    if (!_esTomaPropia(tomaId)) return false;
    final ok = await seguimiento.omitirToma(tomaId, _reloj());
    if (ok) _evento('omitir', 'toma', tomaId);
    notifyListeners();
    return ok;
  }

  /// Corrección controlada de una toma omitida (se conserva el estado anterior).
  /// Devuelve el mensaje de error, o null si se corrigió.
  Future<String?> corregirToma(String tomaId) async {
    if (!_esTomaPropia(tomaId)) return 'No encontramos esa toma.';
    final antes = _logrosDesbloqueados();
    final error = await seguimiento.corregirToma(tomaId, _reloj());
    if (error == null) {
      _evento('corregir', 'toma', tomaId);
      _revisarAvances(antes);
    }
    notifyListeners();
    return error;
  }

  /// Los recordatorios de esta persona con su toma, del más reciente al más antiguo.
  List<({Recordatorio recordatorio, TomaDetalle toma})> get misRecordatorios {
    final u = _usuario;
    if (u == null) return const [];
    final lista = <({Recordatorio recordatorio, TomaDetalle toma})>[];
    for (final r in repo.recordatoriosDeUsuario(u.id)) {
      final t = repo.toma(r.tomaId);
      final m = t == null ? null : repo.medicamento(t.medicamentoId);
      if (t != null && m != null) {
        lista.add((recordatorio: r, toma: TomaDetalle(t, m)));
      }
    }
    lista.sort((a, b) => b.recordatorio.fechaHoraProgramada
        .compareTo(a.recordatorio.fechaHoraProgramada));
    return lista;
  }

  /// Activa o desactiva un recordatorio que todavía no se envía y cuya toma sigue pendiente.
  Future<bool> alternarRecordatorio(String id) async {
    final u = _usuario;
    if (u == null) return false;
    for (final r in repo.recordatoriosDeUsuario(u.id)) {
      if (r.id != id) continue;
      final t = repo.toma(r.tomaId);
      if (t == null || t.estado != EstadoToma.pendiente) return false;
      if (r.estado == EstadoRecordatorio.programado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.cancelado));
      } else if (r.estado == EstadoRecordatorio.cancelado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.programado));
      } else {
        return false;
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  // ---------------- Alertas a mis cuidadores y reglas de aviso ----------------

  /// Las alertas enviadas a los cuidadores de esta persona (solo consulta).
  List<AlertaDetalle> get misAlertas {
    final u = _usuario;
    if (u == null) return const <AlertaDetalle>[];
    final lista = <AlertaDetalle>[];
    for (final a in repo.todasLasAlertas()) {
      final d = _detalleDe(a);
      if (d != null && d.paciente.id == u.id) lista.add(d);
    }
    lista.sort((a, b) => b.alerta.fechaHoraEnvio.compareTo(a.alerta.fechaHoraEnvio));
    return lista;
  }

  /// Ajustes avisos de [AppState].
  AjustesAvisos get ajustesAvisos {
    final u = _usuario;
    return u == null ? const AjustesAvisos() : repo.ajustesAvisosDe(u.id);
  }

  /// Guarda ajustes avisos.
  Future<void> guardarAjustesAvisos(AjustesAvisos ajustes) async {
    final u = _usuario;
    if (u == null) return;
    await repo.guardarAjustesAvisos(u.id, ajustes);
    notifyListeners();
  }

  /// RN-12: posponer 10 minutos.
  Future<bool> posponerToma(String tomaId) async {
    if (!_esTomaPropia(tomaId)) return false;
    final ok = await seguimiento.posponerToma(tomaId, _reloj());
    notifyListeners();
    return ok;
  }

  /// Los recordatorios de una toma (inicial y pospuestos), por hora.
  List<Recordatorio> recordatoriosDe(String tomaId) {
    final lista = [...repo.recordatoriosDeToma(tomaId)];
    lista.sort((a, b) => a.fechaHoraProgramada.compareTo(b.fechaHoraProgramada));
    return lista;
  }

  /// Hora del siguiente aviso programado de una toma (null si no hay).
  DateTime? proximoAviso(String tomaId) {
    for (final r in recordatoriosDe(tomaId)) {
      if (r.estado == EstadoRecordatorio.programado) return r.fechaHoraProgramada;
    }
    return null;
  }

  /// La cuenta de tipo Cuidador que usa ese correo (null si no existe o está desactivada).
  Usuario? cuentaCuidador(String correoTexto) {
    final correo = Correo.tryParse(correoTexto);
    if (correo == null) return null;
    if (!repo.remoto) {
      final u = repo.usuarioPorCorreo(correo);
      if (u == null || u.rol != RolUsuario.cuidador || !u.activo) return null;
      return u;
    }
    // Con Supabase no se leen perfiles ajenos: se pregunta al servidor (RPC) y se recuerda.
    if (!_cuentasConsultadas.containsKey(correo.valor)) {
      _cuentasConsultadas[correo.valor] = null;
      unawaited(_consultarCuentaCuidador(correo));
      return null;
    }
    final nombre = _cuentasConsultadas[correo.valor];
    if (nombre == null) return null;
    return Usuario(
      id: '',
      nombre: nombre,
      edad: 0,
      correo: correo,
      contrasenaHash: '',
      rol: RolUsuario.cuidador,
    );
  }

  final Map<String, String?> _cuentasConsultadas = {};

  Future<void> _consultarCuentaCuidador(Correo correo) async {
    final nombre = await nombreDeCuenta(correo.valor, RolUsuario.cuidador);
    if (nombre != null) {
      _cuentasConsultadas[correo.valor] = nombre;
      notifyListeners();
    }
  }

  /// Cuántas veces se pospuso una toma (recordatorios de tipo "pospuesto").
  int vecesPospuesta(String tomaId) => repo
      .recordatoriosDeToma(tomaId)
      .where((r) => r.tipo == TipoRecordatorio.pospuesto)
      .length;

  // ---------------- Perfil ----------------

  /// Cambia nombre, edad y correo. Devuelve el mensaje de error, o null si se guardó.
  Future<String?> actualizarPerfil({
    required String nombre,
    String edad = '',
    DateTime? fechaNacimiento,
    required String correo,
  }) async {
    final u = _usuario;
    if (u == null) return 'Inicia sesión primero.';
    final n = nombre.trim();
    if (n.isEmpty) return 'Escribe tu nombre.';
    final int? e;
    if (fechaNacimiento != null) {
      if (fechaNacimiento.isAfter(_reloj())) return 'La fecha de nacimiento no puede ser futura.';
      e = edadEn(fechaNacimiento, _reloj());
    } else {
      e = int.tryParse(edad.trim());
    }
    if (e == null || e < 1 || e > 120) {
      return fechaNacimiento != null
          ? 'Revisa tu fecha de nacimiento.'
          : 'Escribe una edad válida.';
    }
    final c = Correo.tryParse(correo);
    if (c == null) return 'Escribe un correo válido.';
    final errorCorreo = await auth.cambiarCorreo(u, c);
    if (errorCorreo != null) return errorCorreo;
    // En Supabase el correo cambia hasta que la persona lo confirma.
    final nuevo = u.copiarCon(
        nombre: n, edad: e, correo: auth.remoto ? u.correo : c, fechaNacimiento: fechaNacimiento);
    await repo.guardarUsuario(nuevo);
    _usuario = nuevo;
    _evento('editar_perfil', 'usuario', u.id);
    notifyListeners();
    return null;
  }

  /// Devuelve existe correo.
  bool existeCorreo(String correo) {
    final c = Correo.tryParse(correo);
    return c != null && repo.usuarioPorCorreo(c) != null;
  }

  /// Recuperar acceso en el modo local (ya verificado el correo en la pantalla).
  Future<String?> restablecerContrasena(String correo, String nueva) async {
    final c = Correo.tryParse(correo);
    if (c == null || repo.usuarioPorCorreo(c) == null) return 'No encontramos esa cuenta.';
    return auth.establecerContrasena(nueva, correo: c);
  }

  /// Con Supabase: envía el enlace para recuperar la contraseña.
  Future<String?> enviarRecuperacion(String correo) async {
    final c = Correo.tryParse(correo);
    if (c == null) return 'Escribe un correo válido.';
    return auth.enviarRecuperacion(c);
  }

  /// Contraseña nueva después de abrir el enlace de recuperación.
  Future<String?> establecerNuevaContrasena(String nueva) async {
    final error = await auth.establecerContrasena(nueva);
    if (error == null) {
      _recuperandoContrasena = false;
      notifyListeners();
    }
    return error;
  }

  /// Cancela recuperación (operación de [AppState]).
  void cancelarRecuperacion() {
    _recuperandoContrasena = false;
    notifyListeners();
  }

  /// La zona horaria del teléfono (la que usan las tomas): "UTC-06:00".
  String get zonaDelDispositivo => etiquetaZona(_reloj());

  /// true si la zona guardada en el perfil ya no coincide con la del teléfono.
  bool get zonaCambio {
    final guardada = _usuario?.zonaHoraria;
    return guardada != null && guardada != zonaDelDispositivo;
  }

  /// Acepta la zona actual del teléfono para programar y confirmar tomas.
  Future<void> actualizarZona() async {
    final u = _usuario;
    if (u == null) return;
    final nuevo = u.copiarCon(zonaHoraria: zonaDelDispositivo);
    await repo.guardarUsuario(nuevo);
    _usuario = nuevo;
    notifyListeners();
  }

  /// Suma [cantidad] unidades a las existencias (o las empieza a controlar).
  Future<String?> reabastecerMedicamento(String id, double cantidad) async {
    final m = medicamentoPorId(id);
    if (m == null) return 'No encontramos este medicamento.';
    if (cantidad <= 0 || cantidad > 10000) return 'Escribe una cantidad válida.';
    await repo.guardarMedicamento(
        m.copiarCon(existencias: (m.existencias ?? 0) + cantidad));
    notifyListeners();
    return null;
  }

  /// Devuelve el mensaje de error, o null si se cambió.
  Future<String?> cambiarContrasena(String actual, String nueva) async {
    final u = _usuario;
    if (u == null) return 'Inicia sesión primero.';
    final error = await auth.cambiarContrasena(u, actual, nueva);
    if (error != null) return error;
    _usuario = repo.usuarioPorId(u.id) ?? u;
    _evento('cambiar_contrasena', 'usuario', u.id);
    notifyListeners();
    return null;
  }

  /// Texto JSON con los datos de la persona (sin contraseña), listo para copiar.
  String get exportacionDatos {
    final u = _usuario;
    if (u == null) return '';
    final datos = <String, dynamic>{
      'exportadoEn': _reloj().toIso8601String(),
      'perfil': {
        'nombre': u.nombre,
        'edad': u.edadEn(_reloj()),
        'fechaNacimiento': u.fechaNacimiento?.toIso8601String(),
        'zonaHoraria': u.zonaHoraria,
        'correo': u.correo.valor,
        'tipo': u.rol.name,
        'consentimientoEn': u.consentimientoEn?.toIso8601String(),
      },
      'medicamentos': [
        for (final m in repo.medicamentosDe(u.id))
          {
            'nombre': m.nombre,
            'dosis': m.dosis.texto,
            'horario': m.horario.formato24,
            'horariosAdicionales': [for (final h in m.horariosAdicionales) h.formato24],
            'existencias': m.existencias,
            'frecuencia': m.horario.descripcionFrecuencia,
            'duracion': m.descripcionDuracion,
            'activo': m.activo,
            'indicacionAlimento': m.indicacionAlimento?.etiqueta,
            'informacionAdicional': m.informacionAdicional,
          },
      ],
      'tomas': [
        for (final d in todasMisTomas)
          {
            'medicamento': d.medicamento.nombre,
            'programada': d.toma.fechaHoraProgramada.toIso8601String(),
            'estado': d.toma.estado.name,
            'confirmadaEn': d.toma.fechaHoraConfirmacion?.toIso8601String(),
            'origen': d.toma.origenConfirmacion?.name,
            'estadoAnterior': d.toma.estadoAnterior?.name,
          },
      ],
      'profesionales': [
        for (final v in repo.vinculosProfesionalesDe(u.id))
          {
            'correo': v.correoProfesional.valor,
            'nombre': v.nombre,
            'estado': v.estado.name,
          },
      ],
      'puntos': progreso.puntos,
      'logros': [
        for (final l in progreso.logros.where((l) => l.desbloqueado))
          {'logro': l.definicion.titulo, 'fecha': l.desbloqueadoEn?.toIso8601String()},
      ],
      'cuidadores': [
        for (final c in repo.cuidadoresDe(u.id))
          {
            'nombre': c.nombre,
            'parentesco': c.parentesco.valor,
            'contacto': c.contacto.valor,
            'verificado': c.verificado,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(datos);
  }

  /// Reporte de salud del paciente con sesión, listo para convertir en PDF.
  /// Solo cuenta las dosis cuyo horario ya pasó; nunca incluye contraseñas ni tokens.
  ReporteSalud? reporteDeSalud([OpcionesReporte opciones = const OpcionesReporte(), String? pacienteId]) {
    final yo = _usuario;
    if (yo == null) return null;
    // El paciente exporta lo suyo; el profesional, el de un paciente vinculado.
    final Usuario? u;
    if (pacienteId == null || pacienteId == yo.id) {
      u = yo.rol == RolUsuario.paciente ? yo : null;
    } else {
      u = yo.rol == RolUsuario.profesional && puedeVerPaciente(pacienteId) ? repo.usuarioPorId(pacienteId) : null;
    }
    if (u == null) return null;
    final ahora = _reloj();
    final hoy = soloFecha(ahora);

    final todas = <TomaDetalle>[];
    for (final t in repo.tomasDe(u.id)) {
      final m = repo.medicamento(t.medicamentoId);
      if (m != null) todas.add(TomaDetalle(t, m));
    }
    todas.sort((a, b) => b.toma.fechaHoraProgramada.compareTo(a.toma.fechaHoraProgramada));
    final tomasPasadas = [
      for (final d in todas)
        if (!d.toma.fechaHoraProgramada.isAfter(ahora)) d,
    ];
    final meds = repo.medicamentosDe(u.id);

    // Inicio del periodo.
    DateTime desde;
    final dias = opciones.periodo.dias;
    if (dias != null) {
      desde = sumarDias(hoy, -(dias - 1));
    } else {
      final fechas = <DateTime>[
        for (final d in tomasPasadas) d.toma.fechaHoraProgramada,
        for (final m in meds) m.fechaInicio,
        for (final a in repo.consumosAguaDe(u.id)) a.fechaHora,
        for (final c in repo.comidasDe(u.id)) c.fechaHora,
      ];
      desde = fechas.isEmpty
          ? hoy
          : soloFecha(fechas.reduce((a, b) => a.isBefore(b) ? a : b));
      if (desde.isAfter(hoy)) desde = hoy;
    }
    bool enPeriodo(DateTime f) => !f.isBefore(desde) && !f.isAfter(ahora);

    final tomas = [for (final d in tomasPasadas) if (enPeriodo(d.toma.fechaHoraProgramada)) d];
    EstadoDosisReporte estadoDe(EstadoToma e) => switch (e) {
          EstadoToma.tomada => EstadoDosisReporte.tomada,
          EstadoToma.omitida => EstadoDosisReporte.omitida,
          EstadoToma.pendiente => EstadoDosisReporte.sinRegistrar,
        };
    final filasTomas = [
      for (final d in tomas)
        FilaTomaReporte(
          programada: d.toma.fechaHoraProgramada,
          medicamento: d.medicamento.nombre,
          dosis: d.medicamento.dosis.texto,
          estado: estadoDe(d.toma.estado),
          registradaEn: d.toma.estado == EstadoToma.pendiente ? null : d.toma.fechaHoraConfirmacion,
          corregida: d.toma.estadoAnterior != null,
        ),
    ];

    // Totales y días.
    final porDia = <DateTime, (int, int)>{};
    for (final f in filasTomas) {
      final dia = soloFecha(f.programada);
      final (p, t) = porDia[dia] ?? (0, 0);
      porDia[dia] = (p + 1, t + (f.estado == EstadoDosisReporte.tomada ? 1 : 0));
    }
    var mejor = 0;
    var actual = 0;
    for (var dia = desde; !dia.isAfter(hoy); dia = sumarDias(dia, 1)) {
      final v = porDia[dia];
      if (v == null) continue;
      if (v.$1 == v.$2) {
        actual++;
        if (actual > mejor) mejor = actual;
      } else if (dia != hoy) {
        actual = 0;
      }
    }
    final p = (u.id == yo.id ? progreso : progresoDePaciente(u.id)) ?? ProgresoGamificacion.vacio;
    final resumen = ResumenReporte(
      programadas: filasTomas.length,
      tomadas: filasTomas.where((f) => f.estado == EstadoDosisReporte.tomada).length,
      omitidas: filasTomas.where((f) => f.estado == EstadoDosisReporte.omitida).length,
      sinRegistrar: filasTomas.where((f) => f.estado == EstadoDosisReporte.sinRegistrar).length,
      aTiempo: filasTomas.where((f) => f.aTiempo && !f.corregida).length,
      diasConTomas: porDia.length,
      diasCompletos: porDia.values.where((v) => v.$1 == v.$2).length,
      rachaActual: seguimiento.calcularRacha(u.id, ahora).dias,
      mejorRacha: opciones.periodo == PeriodoReporte.todo ? (p.mejorRacha > mejor ? p.mejorRacha : mejor) : mejor,
    );

    // Gráfica: por día hasta 31 días; por semana (desde el lunes) si es más largo.
    final totalDias = hoy.difference(desde).inDays + 1;
    final semanal = totalDias > 31;
    String dos(int n) => n.toString().padLeft(2, '0');
    const diasSemana = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
    final grafica = <PuntoCumplimiento>[];
    if (!semanal) {
      for (var dia = desde; !dia.isAfter(hoy); dia = sumarDias(dia, 1)) {
        final v = porDia[dia] ?? (0, 0);
        grafica.add(PuntoCumplimiento(
          etiqueta: totalDias <= 7 ? '${diasSemana[dia.weekday - 1]} ${dia.day}' : '${dos(dia.day)}/${dos(dia.month)}',
          desde: dia,
          programadas: v.$1,
          tomadas: v.$2,
        ));
      }
    } else {
      var lunes = sumarDias(desde, -(desde.weekday - 1));
      while (!lunes.isAfter(hoy)) {
        var prog = 0;
        var tom = 0;
        for (var i = 0; i < 7; i++) {
          final v = porDia[sumarDias(lunes, i)];
          if (v != null) {
            prog += v.$1;
            tom += v.$2;
          }
        }
        grafica.add(PuntoCumplimiento(
          etiqueta: '${dos(lunes.day)}/${dos(lunes.month)}',
          desde: lunes,
          programadas: prog,
          tomadas: tom,
        ));
        lunes = sumarDias(lunes, 7);
      }
    }

    // Medicamentos (activos primero) con su cumplimiento del periodo.
    final filasMeds = <FilaMedicamentoReporte>[];
    if (opciones.incluye(SeccionReporte.medicamentos)) {
      final ordenados = [...meds]
        ..sort((a, b) => a.activo == b.activo
            ? a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase())
            : (a.activo ? -1 : 1));
      for (final m in ordenados) {
        final prog = tomas.where((d) => d.medicamento.id == m.id).length;
        final tom = tomas.where((d) => d.medicamento.id == m.id && d.toma.estado == EstadoToma.tomada).length;
        final e = m.existencias;
        filasMeds.add(FilaMedicamentoReporte(
          nombre: m.nombre,
          dosis: m.dosis.texto,
          horarios: [for (final h in m.horarios) h.formato12].join(', '),
          frecuencia: m.horario.descripcionFrecuencia,
          duracion: m.descripcionDuracion,
          inicio: m.fechaInicio,
          fin: m.fechaFin,
          activo: m.activo,
          indicacion: m.indicacionAlimento?.etiqueta,
          existencias: e == null ? null : '${e % 1 == 0 ? e.toInt() : e} ${m.dosis.unidad}',
          notas: (m.informacionAdicional ?? '').trim().isEmpty ? null : m.informacionAdicional!.trim(),
          programadas: prog,
          tomadas: tom,
        ));
      }
    }

    // Historial (con tope para que el PDF no sea enorme).
    final historial = opciones.incluye(SeccionReporte.historial) ? filasTomas : const <FilaTomaReporte>[];
    final recortadas = historial.length > ReporteSalud.limiteTomas
        ? historial.length - ReporteSalud.limiteTomas
        : 0;

    // Agua: solo días con registro.
    final agua = <FilaAguaReporte>[];
    if (opciones.incluye(SeccionReporte.agua)) {
      final totales = <DateTime, int>{};
      for (final a in repo.consumosAguaDe(u.id)) {
        if (!enPeriodo(a.fechaHora)) continue;
        final dia = soloFecha(a.fechaHora);
        totales[dia] = (totales[dia] ?? 0) + a.mililitros;
      }
      final dias = totales.keys.toList()..sort((a, b) => b.compareTo(a));
      for (final d in dias) {
        agua.add(FilaAguaReporte(fecha: d, consumidoMl: totales[d]!, metaMl: repo.metaAguaDe(u.id)));
      }
    }

    final comidas = !opciones.incluye(SeccionReporte.comidas)
        ? const <FilaComidaReporte>[]
        : ([
            for (final c in repo.comidasDe(u.id))
              if (enPeriodo(c.fechaHora))
                FilaComidaReporte(fecha: c.fechaHora, tipo: c.tipo.etiqueta, descripcion: c.descripcion),
          ]..sort((a, b) => b.fecha.compareTo(a.fecha)));

    final observaciones = !opciones.incluye(SeccionReporte.observaciones)
        ? const <FilaObservacionReporte>[]
        : [
            for (final o in repo.observacionesDe(u.id))
              if (enPeriodo(o.fecha))
                FilaObservacionReporte(
                  fecha: o.fecha,
                  profesional: repo.usuarioPorId(o.profesionalId)?.nombre ?? 'Profesional de salud',
                  texto: o.texto,
                  medicamento: o.medicamentoId == null ? null : repo.medicamento(o.medicamentoId!)?.nombre,
                ),
          ];

    final cuidadoresRep = <FilaPersonaReporte>[];
    final profesionalesRep = <FilaPersonaReporte>[];
    if (opciones.incluye(SeccionReporte.red)) {
      for (final c in repo.cuidadoresDe(u.id)) {
        cuidadoresRep.add(FilaPersonaReporte(
          nombre: c.nombre,
          detalle: '${c.parentesco.valor} · ${c.contacto.valor}',
          comparte: [for (final x in PermisoCuidador.values) if (c.comparte(x)) x.etiqueta],
        ));
      }
      for (final v in repo.vinculosProfesionalesDe(u.id)) {
        if (v.estado != EstadoVinculo.activo) continue;
        profesionalesRep.add(FilaPersonaReporte(
          nombre: (v.nombre ?? '').trim().isEmpty ? v.correoProfesional.valor : v.nombre!,
          detalle: [
            if ((v.especialidad ?? '').trim().isNotEmpty) v.especialidad!.trim(),
            v.correoProfesional.valor,
          ].join(' · '),
        ));
      }
    }

    final progresoRep = !opciones.incluye(SeccionReporte.progreso)
        ? null
        : ProgresoReporte(
            puntos: p.puntos,
            nivel: p.nivel.numero,
            nombreNivel: p.nivel.nombre,
            logros: [
              for (final l in p.logros.where((l) => l.desbloqueado))
                FilaLogroReporte(titulo: l.definicion.titulo, fecha: l.desbloqueadoEn),
            ]..sort((a, b) => (b.fecha ?? desde).compareTo(a.fecha ?? desde)),
          );

    return ReporteSalud(
      generadoEn: ahora,
      desde: desde,
      hasta: ahora,
      opciones: opciones,
      paciente: DatosPacienteReporte(
        nombre: u.nombre,
        correo: u.correo.valor,
        edad: u.edadEn(ahora),
        fechaNacimiento: u.fechaNacimiento,
        zonaHoraria: u.zonaHoraria,
      ),
      resumen: resumen,
      grafica: grafica,
      graficaSemanal: semanal,
      medicamentos: filasMeds,
      tomas: recortadas > 0 ? historial.sublist(0, ReporteSalud.limiteTomas) : historial,
      tomasOmitidasPorLimite: recortadas,
      agua: agua,
      metaAguaMl: repo.metaAguaDe(u.id),
      comidas: comidas,
      observaciones: observaciones,
      cuidadores: cuidadoresRep,
      profesionales: profesionalesRep,
      progreso: progresoRep,
    );
  }

  /// Elimina la cuenta y todos sus datos (la confirmación se pide en la pantalla).
  /// Devuelve el mensaje de error, o null si se eliminó.
  Future<String?> eliminarCuenta(String contrasena) async {
    final u = _usuario;
    if (u == null) return 'Inicia sesión primero.';
    if (u.rol == RolUsuario.admin) {
      final otros = repo.usuarios().where((x) => x.rol == RolUsuario.admin && x.id != u.id);
      if (otros.isEmpty) return 'Eres el único administrador; no puedes eliminar esta cuenta.';
    }
    final error = await auth.eliminarCuenta(u, contrasena);
    if (error != null) return error;
    _detener();
    _usuario = null;
    notifyListeners();
    return null;
  }

  // ---------------- Comidas ----------------

  /// Los registros de comida de un día, del desayuno a la cena.
  List<RegistroComida> comidasDe(DateTime dia) {
    final u = _usuario;
    if (u == null) return const <RegistroComida>[];
    final lista = repo
        .comidasDe(u.id)
        .where((c) => mismoDia(c.fechaHora, dia))
        .toList();
    lista.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return lista;
  }

  /// Devuelve resumen comidas que corresponde al valor indicado.
  ResumenComidas resumenComidasDe(DateTime dia) => ResumenComidas(
        fecha: soloFecha(dia),
        tipos: [for (final c in comidasDe(dia)) c.tipo],
      );

  /// Los últimos [cantidad] días, del más antiguo al de hoy.
  List<ResumenComidas> ultimosDiasComidas(int cantidad) {
    final hoy = soloFecha(_reloj());
    return [
      for (var i = cantidad - 1; i >= 0; i--)
        resumenComidasDe(sumarDias(hoy, -i)),
    ];
  }

  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> registrarComida(TipoComida tipo, String descripcion) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) {
      return 'Solo el paciente puede registrar comidas.';
    }
    final texto = descripcion.trim();
    if (texto.length < 2) return 'Escribe qué comiste.';
    if (texto.length > 120) return 'Escribe una descripción más corta (máximo 120 letras).';
    await repo.guardarComida(
      RegistroComida(
        id: generarId(),
        usuarioId: u.id,
        fechaHora: _reloj(),
        tipo: tipo,
        descripcion: texto,
      ),
    );
    notifyListeners();
    return null;
  }

  /// Elimina comida (operación de [AppState]).
  Future<void> eliminarComida(String id) async {
    await repo.eliminarComida(id);
    notifyListeners();
  }

  // ---------------- Agua ----------------

  /// Meta agua ml.
  int get metaAguaMl {
    final u = _usuario;
    return u == null ? metaAguaPorDefectoMl : repo.metaAguaDe(u.id);
  }

  /// Los registros de agua de un día, del más reciente al más antiguo.
  List<ConsumoAgua> consumosAguaDe(DateTime dia) {
    final u = _usuario;
    if (u == null) return const <ConsumoAgua>[];
    final lista = repo
        .consumosAguaDe(u.id)
        .where((c) => mismoDia(c.fechaHora, dia))
        .toList();
    lista.sort((a, b) => b.fechaHora.compareTo(a.fechaHora));
    return lista;
  }

  /// Devuelve resumen agua que corresponde al valor indicado.
  ResumenAgua resumenAguaDe(DateTime dia) {
    final total =
        consumosAguaDe(dia).fold<int>(0, (suma, c) => suma + c.mililitros);
    return ResumenAgua(
      fecha: soloFecha(dia),
      consumidoMl: total,
      metaMl: metaAguaMl,
    );
  }

  /// Los últimos [cantidad] días, del más antiguo al de hoy.
  List<ResumenAgua> ultimosDiasAgua(int cantidad) {
    final hoy = soloFecha(_reloj());
    return [
      for (var i = cantidad - 1; i >= 0; i--) resumenAguaDe(sumarDias(hoy, -i)),
    ];
  }

  /// Días seguidos con la meta de agua cumplida (si hoy aún no se cumple, cuenta desde ayer).
  int get diasSeguidosAgua {
    var dia = soloFecha(_reloj());
    if (!resumenAguaDe(dia).cumplida) dia = sumarDias(dia, -1);
    var dias = 0;
    while (resumenAguaDe(dia).cumplida) {
      dias++;
      dia = sumarDias(dia, -1);
    }
    return dias;
  }

  /// Hoy: todas las tomas en "Tomada" y la meta de agua cumplida.
  bool get diaCompleto {
    final hoy = _reloj();
    final medicinasListas =
        tomasDe(hoy).every((d) => d.toma.estado == EstadoToma.tomada);
    return medicinasListas && resumenAguaDe(hoy).cumplida;
  }

  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> registrarAgua(int mililitros, {bool conMedicina = false}) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) {
      return 'Solo el paciente puede registrar agua.';
    }
    if (mililitros < 50 || mililitros > 2000) {
      return 'Escribe una cantidad de 50 a 2000 ml.';
    }
    final antes = _logrosDesbloqueados();
    await repo.guardarConsumoAgua(
      ConsumoAgua(
        id: generarId(),
        usuarioId: u.id,
        fechaHora: _reloj(),
        mililitros: mililitros,
        conMedicina: conMedicina,
      ),
    );
    notifyListeners();
    _revisarAvances(antes);
    return null;
  }

  /// Deshace agua (operación de [AppState]).
  Future<void> deshacerAgua(String id) async {
    await repo.eliminarConsumoAgua(id);
    notifyListeners();
  }

  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> fijarMetaAgua(int mililitros) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) {
      return 'Solo el paciente puede cambiar su meta.';
    }
    if (mililitros < metaMinimaMl || mililitros > metaMaximaMl) {
      return 'La meta debe ser de $metaMinimaMl a $metaMaximaMl ml.';
    }
    await repo.guardarMetaAgua(u.id, mililitros);
    notifyListeners();
    return null;
  }

  // ---------------- Logros y reporte ----------------

  /// Logros (insignias) del paciente, con el formato de la tarjeta de logros.
  List<Logro> get logros => [
        for (final l in progreso.logros)
          Logro(
            titulo: l.definicion.titulo,
            descripcion: l.definicion.descripcion,
            desbloqueado: l.desbloqueado,
          ),
      ];

  /// Texto de la última semana, listo para copiar y compartir.
  String get reporteSemanal {
    final u = _usuario;
    if (u == null) return '';
    return construirReporteSemanal(
      nombre: u.nombre,
      dias: ultimosDias(7),
      agua: ultimosDiasAgua(7),
      comidas: ultimosDiasComidas(7),
      rachaDias: racha.dias,
    );
  }

  // ---------------- Vistas calculadas ----------------

  /// Racha de [AppState].
  Racha get racha {
    final u = _usuario;
    if (u == null) return Racha.vacia;
    return seguimiento.calcularRacha(u.id, _reloj());
  }

  /// Devuelve resumen que corresponde al valor indicado.
  ResumenDiario resumenDe(DateTime dia) {
    final u = _usuario;
    if (u == null) {
      return ResumenDiario(fecha: soloFecha(dia), programadas: 0, tomadas: 0, omitidas: 0);
    }
    return seguimiento.resumenDiario(u.id, dia);
  }

  /// Devuelve últimos días.
  List<ResumenDiario> ultimosDias(int cantidad) {
    final u = _usuario;
    if (u == null) return const <ResumenDiario>[];
    return seguimiento.ultimosDias(u.id, _reloj(), cantidad);
  }

  /// RN-23: a quién se avisó por una toma omitida.
  List<String> avisosDeToma(String tomaId) {
    return repo.alertasDeToma(tomaId).map((a) {
      final c = repo.cuidador(a.cuidadorId);
      final quien = c == null ? 'un cuidador' : '${c.nombre} (${c.parentesco.valor})';
      final hora = formatoHora12(a.fechaHoraEnvio.hour, a.fechaHoraEnvio.minute);
      switch (a.estado) {
        case EstadoAlerta.enviada:
          return 'Se avisó a $quien a las $hora';
        case EstadoAlerta.pendiente:
          return 'Avisando a $quien...';
        case EstadoAlerta.fallida:
          return 'No se pudo avisar a $quien';
      }
    }).toList();
  }

  // ---------------- Cuidador: sus alertas ----------------

  /// Las fichas de cuidador (de cualquier paciente) que usan el correo de esta cuenta.
  /// Así se vincula una cuenta de tipo Cuidador con los pacientes que la agregaron.
  List<Cuidador> get _vinculos {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.cuidador) return const <Cuidador>[];
    final propio = Contacto(tipo: TipoContacto.correo, valor: u.correo.valor);
    return repo.todosLosCuidadores().where((c) => c.contacto == propio).toList();
  }

  /// Las personas que me agregaron como cuidador.
  List<Usuario> get pacientesACargo {
    final ids = _vinculos.map((c) => c.usuarioId).toSet();
    final lista = <Usuario>[];
    for (final id in ids) {
      final p = repo.usuarioPorId(id);
      if (p != null) lista.add(p);
    }
    lista.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }

  /// Cómo va hoy una persona a mi cuidado (null si no me agregó como cuidador).
  ResumenDiario? resumenHoyDePaciente(String pacienteId) {
    if (!pacientesACargo.any((p) => p.id == pacienteId)) return null;
    return seguimiento.resumenDiario(pacienteId, _reloj());
  }

  /// El agua de hoy de una persona a mi cuidado (null si no me agregó como cuidador).
  ResumenAgua? aguaHoyDePaciente(String pacienteId) {
    if (!pacientesACargo.any((p) => p.id == pacienteId)) return null;
    final hoy = _reloj();
    final total = repo
        .consumosAguaDe(pacienteId)
        .where((c) => mismoDia(c.fechaHora, hoy))
        .fold<int>(0, (suma, c) => suma + c.mililitros);
    return ResumenAgua(
      fecha: soloFecha(hoy),
      consumidoMl: total,
      metaMl: repo.metaAguaDe(pacienteId),
    );
  }

  /// Alertas dirigidas a esta cuenta, de la más reciente a la más antigua.
  List<AlertaDetalle> get alertasRecibidas {
    final ids = _vinculos.map((c) => c.id).toSet();
    if (ids.isEmpty) return const <AlertaDetalle>[];
    final lista = <AlertaDetalle>[];
    for (final a in repo.todasLasAlertas()) {
      if (!ids.contains(a.cuidadorId)) continue;
      final d = _detalleDe(a);
      if (d != null) lista.add(d);
    }
    lista.sort((a, b) => b.alerta.fechaHoraEnvio.compareTo(a.alerta.fechaHoraEnvio));
    return lista;
  }

  /// Una alerta, solo si esta cuenta puede verla (su cuidador o el administrador).
  AlertaDetalle? alertaVisible(String id) {
    final u = _usuario;
    final a = repo.alerta(id);
    if (u == null || a == null) return null;
    final d = _detalleDe(a);
    if (d == null) return null;
    if (u.rol == RolUsuario.admin) return d;
    if (u.rol == RolUsuario.cuidador && _vinculos.any((c) => c.id == a.cuidadorId)) return d;
    return null;
  }

  AlertaDetalle? _detalleDe(AlertaCuidador a) {
    final toma = repo.toma(a.tomaId);
    final med = toma == null ? null : repo.medicamento(toma.medicamentoId);
    final paciente = med == null ? null : repo.usuarioPorId(med.usuarioId);
    final cuidador = repo.cuidador(a.cuidadorId);
    if (toma == null || med == null || paciente == null || cuidador == null) return null;
    return AlertaDetalle(
      alerta: a,
      toma: toma,
      medicamento: med,
      paciente: paciente,
      cuidador: cuidador,
    );
  }

  /// Registra que el cuidador ya se comunicó con la persona.
  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> registrarAtencion(String alertaId, MedioContacto medio, String nota) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.cuidador) {
      return 'Solo el cuidador puede registrar la atención.';
    }
    final d = alertaVisible(alertaId);
    if (d == null) return 'No encontramos esa alerta.';
    if (d.alerta.atendida) return 'Esta alerta ya fue atendida.';
    final texto = nota.trim();
    if (texto.length < 3) return 'Escribe una nota breve de lo que hablaron.';

    await repo.guardarAlerta(
      d.alerta.copyWith(atendidaEn: _reloj(), medio: medio, nota: texto),
    );
    _evento('atender', 'alerta', alertaId, medio.name);
    notifyListeners();
    return null;
  }

  // ---------------- Administrador: cuentas y resumen ----------------

  /// Todas las cuentas: primero pacientes, luego cuidadores y administradores.
  List<Usuario> get usuarios {
    if (_usuario?.rol != RolUsuario.admin) return const <Usuario>[];
    final lista = repo.usuarios();
    lista.sort((a, b) {
      final porRol = a.rol.index.compareTo(b.rol.index);
      return porRol != 0 ? porRol : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
    });
    return lista;
  }

  /// Devuelve usuario por id.
  Usuario? usuarioPorId(String id) => repo.usuarioPorId(id);

  /// Cuántas medicinas tiene registradas una cuenta (solo lo ve el administrador).
  int medicinasDe(String usuarioId) {
    if (_usuario?.rol != RolUsuario.admin) return 0;
    return repo.medicamentosDe(usuarioId).length;
  }

  /// Resumen admin de [AppState].
  ResumenAdmin get resumenAdmin {
    if (_usuario?.rol != RolUsuario.admin) return ResumenAdmin.vacio;
    final todos = repo.usuarios();
    return ResumenAdmin(
      usuarios: todos.length,
      pacientes: todos.where((u) => u.rol == RolUsuario.paciente).length,
      cuidadores: todos.where((u) => u.rol == RolUsuario.cuidador).length,
      administradores: todos.where((u) => u.rol == RolUsuario.admin).length,
      medicinas: repo.todosLosMedicamentos().length,
      tomasOmitidas: repo.todasLasTomas().where((t) => t.estado == EstadoToma.omitida).length,
      alertasSinAtender: repo.todasLasAlertas().where((a) => !a.atendida).length,
      profesionales: todos.where((u) => u.rol == RolUsuario.profesional).length,
      tomasProgramadas: repo.todasLasTomas().where((t) => t.estado != EstadoToma.pendiente).length,
      tomasTomadas: repo.todasLasTomas().where((t) => t.estado == EstadoToma.tomada).length,
      catalogo: repo.catalogoMedicamentos().length,
      usuariosInactivos: todos.where((u) => !u.activo).length,
    );
  }

  /// Cambia el nombre, el tipo de usuario o activa/desactiva una cuenta.
  /// Devuelve el mensaje de error, o null si se guardó.
  Future<String?> editarUsuario(
    String id, {
    required String nombre,
    required RolUsuario rol,
    required bool activo,
  }) async {
    final yo = _usuario;
    if (yo == null || yo.rol != RolUsuario.admin) {
      return 'Solo el administrador puede editar cuentas.';
    }
    final objetivo = repo.usuarioPorId(id);
    if (objetivo == null) return 'No encontramos esa cuenta.';
    final n = nombre.trim();
    if (n.isEmpty) return 'Escribe el nombre.';
    if (objetivo.id == yo.id && (rol != RolUsuario.admin || !activo)) {
      return 'No puedes quitarte el acceso de administrador ni desactivar tu propia cuenta.';
    }

    final nuevo = objetivo.copiarCon(nombre: n, rol: rol, activo: activo);
    await repo.guardarUsuario(nuevo);
    if (nuevo.id == yo.id) _usuario = nuevo;
    _evento('editar', 'usuario', id, '${rol.name}${activo ? '' : ' (inactiva)'}');
    if (objetivo.rol != rol) {
      _notificar(id, TipoNotificacion.sistema, 'Tu tipo de cuenta cambió',
          'Ahora tu cuenta es de tipo ${rol.etiqueta}.', 'rol:${rol.name}:${_reloj().millisecondsSinceEpoch}');
    }
    notifyListeners();
    return null;
  }

  // ---------------- Bitácora ----------------

  /// Registra una acción en la bitácora. Nunca interrumpe la acción principal.
  void _evento(String accion, String entidad, [String? entidadId, String? detalle]) {
    final evento = EventoBitacora(
      id: generarId(),
      fecha: _reloj(),
      usuarioId: _usuario?.id,
      accion: accion,
      entidad: entidad,
      entidadId: entidadId,
      detalle: detalle,
    );
    unawaited(repo.registrarEvento(evento).catchError((Object _) {}));
  }

  /// La bitácora completa, de lo más reciente a lo más antiguo (solo administrador).
  List<EventoBitacora> get bitacora {
    if (!puede(Permiso.verBitacora)) return const <EventoBitacora>[];
    final lista = [...repo.bitacora()];
    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  // ---------------- Notificaciones ----------------

  /// Configuración de [AppState].
  ConfiguracionSistema get configuracion => repo.configuracionSistema();

  /// Crea una notificación si el tipo está activo y no existe ya (misma clave).
  void _notificar(
    String usuarioId,
    TipoNotificacion tipo,
    String titulo,
    String mensaje,
    String clave, {
    String? referenciaId,
  }) {
    if (!configuracion.activa(tipo)) return;
    if (!repo.preferenciasDe(usuarioId).permite(tipo)) return;
    final n = Notificacion(
      id: generarId(),
      usuarioId: usuarioId,
      tipo: tipo,
      titulo: titulo,
      mensaje: mensaje,
      fecha: _reloj(),
      clave: clave,
      referenciaId: referenciaId,
    );
    unawaited(repo.guardarNotificacion(n).then((nueva) {
      if (nueva && usuarioId == _usuario?.id) notifyListeners();
    }).catchError((Object _) {}));
  }

  /// Mis notificaciones, de la más reciente a la más antigua.
  List<Notificacion> get misNotificaciones {
    final u = _usuario;
    if (u == null) return const <Notificacion>[];
    final lista = repo.notificacionesDe(u.id);
    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  /// Notificaciones sin leer.
  int get notificacionesSinLeer => misNotificaciones.where((n) => !n.leida).length;

  /// Marca notificaciones leidas.
  Future<void> marcarNotificacionesLeidas([Iterable<String>? ids]) async {
    final u = _usuario;
    if (u == null) return;
    final lista = ids?.toList() ?? [for (final n in misNotificaciones) if (!n.leida) n.id];
    if (lista.isEmpty) return;
    await repo.marcarNotificacionesLeidas(u.id, lista);
    notifyListeners();
  }

  /// Revisa tomas pendientes y avisa (una sola vez por toma) a la persona y,
  /// si tienen cuenta, a sus cuidadores.
  void _avisarPendientes(Usuario u, DateTime ahora, List<AlertaCuidador> nuevas) {
    final p = preferencias;
    for (final d in tomasDe(ahora)) {
      final t = d.toma;
      if (t.estado != EstadoToma.pendiente) continue;
      final retraso = ahora.difference(t.fechaHoraProgramada);
      if (p.pendientes && retraso >= Duration(minutes: p.minutosPendiente)) {
        _notificar(u.id, TipoNotificacion.dosisPendiente, 'Dosis pendiente',
            'Tienes una dosis sin registrar. Si ya la tomaste, márcala.', 'toma:${t.id}:pendiente',
            referenciaId: t.id);
      }
      if (p.pendientes && p.segundoRecordatorio && retraso >= Duration(minutes: p.minutosSegundo)) {
        _notificar(u.id, TipoNotificacion.dosisPendiente, 'Segundo recordatorio',
            'Tu dosis sigue sin registrarse.', 'toma:${t.id}:segundo',
            referenciaId: t.id);
      }
    }
    for (final a in nuevas) {
      final c = repo.cuidador(a.cuidadorId);
      if (c == null) continue;
      final correo = Correo.tryParse(c.contacto.valor);
      final cuenta = correo == null ? null : repo.usuarioPorCorreo(correo);
      if (cuenta == null || cuenta.rol != RolUsuario.cuidador) continue;
      _notificar(
          cuenta.id,
          TipoNotificacion.alertaCuidador,
          a.tipo == TipoAlerta.omitida ? 'Dosis no confirmada' : 'Dosis pendiente',
          a.tipo == TipoAlerta.omitida
              ? '${u.nombre} no ha confirmado una dosis programada.'
              : '${u.nombre} tiene una dosis pendiente.',
          'alerta:${a.id}',
          referenciaId: a.id);
    }
    _avisarTratamientos(u, ahora);
    _avisarExistencias(u, ahora);
    _avisarCitas(u, ahora);
    // Lunes: reporte de seguimiento semanal para los profesionales autorizados.
    if (ahora.weekday == DateTime.monday && ahora.hour >= 8) {
      _avisarRed(u.id, TipoNotificacion.reporte, 'Reporte semanal disponible',
          'Ya puedes consultar el seguimiento semanal de ${u.nombre}.',
          'reporte:${u.id}:${_claveDia(ahora)}',
          profesionales: true, cuidadores: false, referenciaId: u.id);
    }
  }

  /// Tratamientos por terminar (2 días antes) y revisión mensual de los continuos.
  void _avisarTratamientos(Usuario u, DateTime ahora) {
    final hoy = soloFecha(ahora);
    for (final m in repo.medicamentosDe(u.id).where((m) => m.activo)) {
      final fin = m.fechaFin;
      if (fin != null) {
        final faltan = soloFecha(fin).difference(hoy).inDays;
        if (faltan >= 0 && faltan <= 2) {
          _notificar(u.id, TipoNotificacion.tratamiento, 'Tratamiento por terminar',
              '${m.nombre} termina pronto. Revisa las indicaciones con tu profesional de salud.',
              'tratamiento:${m.id}:fin', referenciaId: m.id);
          _avisarRed(u.id, TipoNotificacion.tratamiento, 'Tratamiento por revisar',
              'Un tratamiento de ${u.nombre} está por terminar.', 'tratamiento:${m.id}:fin:red',
              permiso: PermisoCuidador.revisionTratamiento, profesionales: true, referenciaId: u.id);
        }
      } else {
        final dias = hoy.difference(soloFecha(m.fechaInicio)).inDays;
        if (dias >= 30 && dias % 30 == 0) {
          _notificar(u.id, TipoNotificacion.tratamiento, 'Revisa tu tratamiento',
              'Llevas $dias días con ${m.nombre}. Es buen momento para revisarlo con tu profesional de salud.',
              'tratamiento:${m.id}:revision:${_claveDia(hoy)}', referenciaId: m.id);
        }
      }
    }
  }

  static String _claveDia(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Cuentas de cuidador del paciente que comparten [permiso].
  List<Usuario> _cuidadoresConPermiso(String pacienteId, PermisoCuidador permiso) {
    final lista = <Usuario>[];
    for (final c in repo.cuidadoresDe(pacienteId)) {
      if (!c.comparte(permiso) || c.contacto.tipo != TipoContacto.correo) continue;
      final correo = Correo.tryParse(c.contacto.valor);
      final cuenta = correo == null ? null : repo.usuarioPorCorreo(correo);
      if (cuenta != null && cuenta.rol == RolUsuario.cuidador && cuenta.activo) lista.add(cuenta);
    }
    return lista;
  }

  /// Cuentas de profesionales con vínculo activo con el paciente.
  List<Usuario> _profesionalesDe(String pacienteId) {
    final lista = <Usuario>[];
    for (final v in repo.vinculosProfesionalesDe(pacienteId).where((v) => v.activo)) {
      final cuenta = repo.usuarioPorCorreo(v.correoProfesional);
      if (cuenta != null && cuenta.rol == RolUsuario.profesional && cuenta.activo) lista.add(cuenta);
    }
    return lista;
  }

  void _avisarCuidadores(Usuario paciente, PermisoCuidador permiso, TipoNotificacion tipo, String titulo,
      String mensaje, String clave) {
    for (final c in _cuidadoresConPermiso(paciente.id, permiso)) {
      _notificar(c.id, tipo, titulo, mensaje, clave, referenciaId: paciente.id);
    }
  }

  /// Avisa a la red de cuidado autorizada (cuidadores con el permiso indicado y/o profesionales).
  /// Con Supabase estos avisos los crea el servidor (triggers); aquí se cubre el modo local.
  void _avisarRed(
    String pacienteId,
    TipoNotificacion tipo,
    String titulo,
    String mensaje,
    String clave, {
    PermisoCuidador? permiso,
    bool profesionales = false,
    bool cuidadores = true,
    String? referenciaId,
  }) {
    if (cuidadores && permiso != null) {
      for (final c in _cuidadoresConPermiso(pacienteId, permiso)) {
        _notificar(c.id, tipo, titulo, mensaje, clave, referenciaId: referenciaId);
      }
    }
    if (profesionales) {
      for (final pr in _profesionalesDe(pacienteId)) {
        _notificar(pr.id, tipo, titulo, mensaje, clave, referenciaId: referenciaId);
      }
    }
  }

  // ---------------- Incidencias y solicitudes de revisión ----------------

  /// El paciente reporta una incidencia o pide una revisión a su red autorizada.
  Future<String?> reportarSeguimiento(TipoSolicitud tipo, String mensaje) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return 'Solo el paciente puede enviar reportes.';
    final t = mensaje.trim();
    if (t.length < 5) return 'Describe brevemente lo que pasa.';
    if (t.length > 500) return 'Escribe un mensaje más corto (máximo 500 caracteres).';
    final s = SolicitudSeguimiento(id: generarId(), pacienteId: u.id, tipo: tipo, mensaje: t, fecha: _reloj());
    await repo.guardarSolicitud(s);
    _evento('crear', 'solicitud', s.id, tipo.name);
    _avisarRed(
      u.id,
      TipoNotificacion.incidencia,
      tipo == TipoSolicitud.incidencia ? 'Incidencia reportada' : 'Solicitud de revisión',
      '${u.nombre} ${tipo == TipoSolicitud.incidencia ? 'reportó una incidencia' : 'pidió revisar su tratamiento'}.',
      'solicitud:${s.id}',
      permiso: PermisoCuidador.incidencias,
      profesionales: true,
      referenciaId: u.id,
    );
    notifyListeners();
    return null;
  }

  /// Devuelve solicitudes que corresponde al valor indicado.
  List<SolicitudSeguimiento> solicitudesDe(String pacienteId) {
    if (!puedeVerPaciente(pacienteId)) return const <SolicitudSeguimiento>[];
    final l = repo.solicitudesDe(pacienteId);
    l.sort((a, b) => b.fecha.compareTo(a.fecha));
    return l;
  }

  // ---------------- Preferencias y notificaciones del dispositivo ----------------

  /// Preferencias de [AppState].
  PreferenciasNotificacion get preferencias {
    final u = _usuario;
    return u == null ? const PreferenciasNotificacion() : repo.preferenciasDe(u.id);
  }

  /// Guarda preferencias (operación de [AppState]).
  Future<String?> guardarPreferencias(PreferenciasNotificacion nuevas) async {
    final u = _usuario;
    if (u == null) return 'Inicia sesión primero.';
    final error = nuevas.validar();
    if (error != null) return error;
    await repo.guardarPreferencias(u.id, nuevas);
    _evento('editar', 'preferencias');
    notifyListeners();
    await reprogramarRecordatorios();
    return null;
  }

  /// Pide permiso al sistema y activa los avisos en este dispositivo.
  Future<bool> activarNotificacionesDelDispositivo() async {
    final ok = await dispositivo.pedirPermiso();
    final u = _usuario;
    if (u != null && ok && dispositivo.puedeProgramar && !preferencias.recordatoriosEnDispositivo) {
      // El servidor ya no duplica por push los recordatorios que programa este teléfono.
      await repo.guardarPreferencias(u.id, preferencias.copiarCon(recordatoriosEnDispositivo: true));
    }
    await _registrarDispositivo();
    await reprogramarRecordatorios();
    notifyListeners();
    return ok;
  }

  Future<void> _prepararNotificaciones() async {
    await dispositivo.inicializar(alTocar: (payload) {
      if (payload != null && payload.isNotEmpty) _aperturas.add(payload);
    });
    _subsPush.add(push.abiertos.listen((m) {
      final id = m.notificacionId;
      if (id != null) unawaited(repo.confirmarEntrega(id).catchError((Object _) {}));
      _aperturas.add(m.payload);
    }));
    _subsPush.add(push.recibidos.listen((m) async {
      final id = m.notificacionId;
      if (id != null) unawaited(repo.confirmarEntrega(id).catchError((Object _) {}));
      // Con la app abierta Android no muestra el push: se muestra como aviso local.
      await dispositivo.mostrarAhora(
        id: RecordatorioProgramado.idEstable(id ?? m.payload),
        titulo: m.titulo ?? 'MediHora',
        mensaje: m.mensaje ?? 'Tienes un nuevo aviso.',
        payload: m.payload,
      );
      unawaited(recargarDatos());
    }));
    _subsPush.add(push.tokensNuevos.listen((t) {
      if (_usuario != null) unawaited(repo.registrarDispositivo(t, push.plataforma).catchError((Object _) {}));
    }));
    if (_usuario != null) unawaited(_registrarDispositivo());
  }

  Future<void> _registrarDispositivo() async {
    if (_usuario == null || !push.disponible || !preferencias.push) return;
    final token = await push.registrar();
    if (token == null) return;
    try {
      await repo.registrarDispositivo(token, push.plataforma);
    } on ErrorDatos catch (e) {
      _errorConexion = e.mensaje;
    }
  }

  /// Indica si está push disponible.
  bool get pushDisponible => push.disponible;
  /// Indica si está avisos en dispositivo.
  bool get avisosEnDispositivo => dispositivo.puedeProgramar;

  void _programarPronto() {
    if (_usuario?.rol != RolUsuario.paciente || !dispositivo.puedeProgramar) return;
    _timerProgramacion?.cancel();
    _timerProgramacion = Timer(const Duration(milliseconds: 800), () => unawaited(reprogramarRecordatorios()));
  }

  /// Calcula y programa en el teléfono los recordatorios de las próximas 48 horas.
  /// Se llama sola tras cada cambio; los avisos de tomas ya registradas se cancelan.
  Future<List<RecordatorioProgramado>> reprogramarRecordatorios() async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) {
      _planActual = const [];
      return _planActual;
    }
    final ahora = _reloj();
    final meds = repo.medicamentosDe(u.id);
    final ocurrencias = _planificador.ocurrencias(
      medicamentos: meds,
      tomas: repo.tomasDe(u.id),
      ahora: ahora,
      proximas: (m) => seguimiento.proximasTomas(m, ahora, cantidad: 12),
    );
    _planActual = _planificador.planificar(
      ocurrencias: ocurrencias,
      preferencias: preferencias,
      ahora: ahora,
      medicamentos: meds,
    );
    _planActual = [..._planActual, ..._recordatoriosDeCitas(u.id, ahora)]
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    if (dispositivo.puedeProgramar) {
      try {
        await dispositivo.programar(_planActual);
      } catch (_) {
        // Un fallo del sistema operativo no debe interrumpir la app.
      }
    }
    return _planActual;
  }

  // ---------------- Mi progreso y recompensas ----------------

  /// Indica si está gamificacion activa.
  bool get gamificacionActiva => configuracion.gamificacionActiva;

  ProgresoGamificacion _calcularProgreso(String pacienteId) {
    final meds = repo.medicamentosDe(pacienteId);
    final hoy = _reloj();
    return _gamificacion.calcular(
      tomas: repo.tomasDe(pacienteId),
      ahora: hoy,
      nombresMedicamento: {for (final m in meds) m.id: m.nombre},
      agua: repo.consumosAguaDe(pacienteId),
      metaAguaMl: repo.metaAguaDe(pacienteId),
      logros: repo.catalogoLogros(),
      recompensas: repo.catalogoRecompensas(),
      comidasPrincipalesHoy: pacienteId == _usuario?.id
          ? resumenComidasDe(hoy).tipos.where((t) => t.esPrincipal).toSet().length
          : null,
    );
  }

  /// El progreso del paciente en sesión (se calcula a partir de sus tomas).
  ProgresoGamificacion get progreso {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return ProgresoGamificacion.vacio;
    if (_revisionProgreso != _revision) {
      _progresoCache = _calcularProgreso(u.id);
      _revisionProgreso = _revision;
    }
    return _progresoCache;
  }

  /// Progreso de un paciente vinculado (cuidador o profesional autorizado).
  ProgresoGamificacion? progresoDePaciente(String pacienteId) {
    if (!puedeVerPaciente(pacienteId)) return null;
    final guardado = _progresoPacientes[pacienteId];
    if (guardado != null && guardado.$1 == _revision) return guardado.$2;
    final p = _calcularProgreso(pacienteId);
    _progresoPacientes[pacienteId] = (_revision, p);
    return p;
  }

  Set<String> _logrosDesbloqueados() => {
        for (final l in progreso.logros)
          if (l.desbloqueado) l.definicion.codigo,
      };

  /// Después de registrar algo, detecta logros, recompensas, niveles y retos nuevos.
  void _revisarAvances(Set<String> logrosAntes) {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return;
    final p = progreso;
    final nuevos = [
      for (final l in p.logros)
        if (l.desbloqueado && !logrosAntes.contains(l.definicion.codigo)) l,
    ];
    for (final l in nuevos) {
      _notificar(u.id, TipoNotificacion.logro,
          l.definicion.codigo == 'racha_3'
              ? '¡Has alcanzado una racha de 3 días!'
              : '¡Felicidades! Nueva insignia: ${l.definicion.titulo}',
          '${l.definicion.descripcion} +${l.definicion.puntos} puntos.', 'logro:${l.definicion.codigo}');
      _evento('desbloquear', 'logro', l.definicion.codigo);
    }
    for (final r in p.recompensas.where((r) => !r.desbloqueada)) {
      final req = r.recompensa.puntosRequeridos;
      if (p.puntos >= req * 0.8) {
        _notificar(u.id, TipoNotificacion.avance, '¡Estás cerca!',
            'Te faltan ${req - p.puntos} puntos para "${r.recompensa.titulo}".', 'cerca:${r.recompensa.codigo}');
      }
      break; // solo la siguiente recompensa
    }
    for (final r in p.recompensas.where((r) => r.desbloqueada)) {
      _notificar(u.id, TipoNotificacion.logro, 'Recompensa desbloqueada',
          '${r.recompensa.titulo}: ${r.recompensa.descripcion}', 'recompensa:${r.recompensa.codigo}');
    }
    if (p.nivel.numero > 1) {
      _notificar(u.id, TipoNotificacion.avance, '¡Nuevo nivel desbloqueado: ${p.nivel.numero}!',
          'Ahora eres nivel "${p.nivel.nombre}". Sigue así.', 'nivel:${p.nivel.numero}');
    }
    for (final m in p.movimientos.where((m) => m.tipo == TipoMovimiento.retoSemanal)) {
      _notificar(u.id, TipoNotificacion.avance, '¡Completaste tu objetivo semanal!', '${m.motivo} (+${m.puntos} puntos).',
          'reto:${m.clave}');
    }
    if (nuevos.isNotEmpty && gamificacionActiva) {
      celebraciones.value = [...celebraciones.value, ...nuevos];
    }
  }

  /// La interfaz ya mostró la animación de estos logros.
  void celebracionesMostradas() => celebraciones.value = const [];

  // ---------------- Pacientes vinculados (cuidador y profesional) ----------------

  /// Mis vínculos con profesionales (paciente).
  List<VinculoProfesional> get misProfesionales {
    final u = _usuario;
    if (u == null) return const <VinculoProfesional>[];
    final lista = repo.vinculosProfesionalesDe(u.id).where((v) => v.activo).toList();
    lista.sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return lista;
  }

  /// Nombre de la cuenta con ese correo y rol (para mostrar antes de vincular).
  Future<String?> nombreDeCuenta(String correoTexto, RolUsuario rol) async {
    final c = Correo.tryParse(correoTexto);
    if (c == null) return null;
    try {
      return await repo.nombreDeCuenta(c, rol);
    } on ErrorDatos {
      return null;
    }
  }

  /// El paciente autoriza a un profesional de salud. Devuelve el error o null.
  Future<String?> agregarProfesional({
    required String correo,
    String nombre = '',
    String especialidad = '',
    bool permiteObservaciones = true,
  }) async {
    final u = _usuario;
    if (u == null || !puede(Permiso.vincularCuidadoresYProfesionales)) {
      return 'Solo el paciente puede autorizar profesionales.';
    }
    final c = Correo.tryParse(correo);
    if (c == null) return 'Escribe un correo válido.';
    if (c == u.correo) return 'No puedes vincularte contigo.';
    if (misProfesionales.any((v) => v.correoProfesional == c)) {
      return 'Ese profesional ya está autorizado.';
    }
    final v = VinculoProfesional(
      id: generarId(),
      pacienteId: u.id,
      correoProfesional: c,
      nombre: nombre.trim().isEmpty ? null : nombre.trim(),
      especialidad: especialidad.trim().isEmpty ? null : especialidad.trim(),
      creadoEn: _reloj(),
      permiteObservaciones: permiteObservaciones,
    );
    await repo.guardarVinculoProfesional(v);
    _evento('autorizar', 'profesional', v.id);
    // Aviso al profesional (si ya tiene cuenta). Con servidor lo crea el trigger.
    final prof = repo.usuarioPorCorreo(c);
    if (prof != null && prof.rol == RolUsuario.profesional && prof.activo) {
      _notificar(prof.id, TipoNotificacion.sistema, 'Nuevo paciente',
          '${u.nombre} te autorizó para darle seguimiento en MediHora.', 'vinculo:${v.id}',
          referenciaId: u.id);
    }
    notifyListeners();
    return null;
  }

  /// Quita el acceso del profesional (se conserva el registro con fecha de revocación).
  Future<void> revocarProfesional(String vinculoId) async {
    final u = _usuario;
    if (u == null) return;
    for (final v in repo.vinculosProfesionalesDe(u.id)) {
      if (v.id != vinculoId) continue;
      await repo.guardarVinculoProfesional(v.revocar(_reloj()));
      _evento('revocar', 'profesional', vinculoId);
      notifyListeners();
      return;
    }
  }

  /// Cuenta registrada en los últimos 7 días (se toma la fecha de su consentimiento).
  bool esCuentaNueva(Usuario u) {
    final f = u.consentimientoEn;
    return f != null && _reloj().difference(f) < const Duration(days: 7);
  }

  List<VinculoProfesional> get _vinculosComoProfesional {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.profesional) return const <VinculoProfesional>[];
    return repo
        .todosLosVinculosProfesionales()
        .where((v) => v.activo && v.correoProfesional == u.correo)
        .toList();
  }

  /// Pacientes que autorizaron al profesional en sesión.
  List<Usuario> get pacientesAutorizados {
    if (!profesionalHabilitado) return const <Usuario>[];
    final lista = <Usuario>[];
    for (final id in _vinculosComoProfesional.map((v) => v.pacienteId).toSet()) {
      final p = repo.usuarioPorId(id);
      if (p != null) lista.add(p);
    }
    lista.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }

  /// Pacientes que la cuenta en sesión puede consultar según su rol.
  List<Usuario> get pacientesVinculados {
    switch (_usuario?.rol) {
      case RolUsuario.cuidador:
        return pacientesACargo;
      case RolUsuario.profesional:
        return pacientesAutorizados;
      default:
        return const <Usuario>[];
    }
  }

  /// Regla central de autorización del lado del cliente (RLS la repite en el servidor).
  bool puedeVerPaciente(String pacienteId) {
    final u = _usuario;
    if (u == null) return false;
    if (u.id == pacienteId) return true;
    switch (u.rol) {
      case RolUsuario.admin:
        return true;
      case RolUsuario.cuidador:
        return pacientesACargo.any((p) => p.id == pacienteId);
      case RolUsuario.profesional:
        return profesionalHabilitado && _vinculosComoProfesional.any((v) => v.pacienteId == pacienteId);
      case RolUsuario.paciente:
        return false;
    }
  }

  /// Devuelve medicamentos de paciente.
  List<Medicamento> medicamentosDePaciente(String pacienteId) {
    if (!puedeVerPaciente(pacienteId)) return const <Medicamento>[];
    final lista = repo.medicamentosDe(pacienteId);
    lista.sort((a, b) {
      if (a.activo != b.activo) return a.activo ? -1 : 1;
      return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
    });
    return lista;
  }

  /// Tomas de un paciente vinculado, de la más reciente a la más antigua.
  List<TomaDetalle> tomasDePaciente(String pacienteId, {DateTime? dia}) {
    if (!puedeVerPaciente(pacienteId)) return const <TomaDetalle>[];
    final lista = <TomaDetalle>[];
    for (final t in repo.tomasDe(pacienteId)) {
      if (dia != null && !mismoDia(t.fechaHoraProgramada, dia)) continue;
      if (t.fechaHoraProgramada.isAfter(_reloj().add(const Duration(days: 1)))) continue;
      final m = repo.medicamento(t.medicamentoId);
      if (m != null) lista.add(TomaDetalle(t, m));
    }
    lista.sort((a, b) => dia != null
        ? a.toma.fechaHoraProgramada.compareTo(b.toma.fechaHoraProgramada)
        : b.toma.fechaHoraProgramada.compareTo(a.toma.fechaHoraProgramada));
    return lista;
  }

  /// Devuelve últimos días de paciente.
  List<ResumenDiario> ultimosDiasDePaciente(String pacienteId, int cantidad) {
    if (!puedeVerPaciente(pacienteId)) return const <ResumenDiario>[];
    return seguimiento.ultimosDias(pacienteId, _reloj(), cantidad);
  }

  /// Cumplimiento (%) de los últimos [dias] días con tomas ya resueltas.
  double cumplimientoDe(String pacienteId, {int dias = 7}) {
    final lista = pacienteId == _usuario?.id
        ? ultimosDias(dias)
        : ultimosDiasDePaciente(pacienteId, dias);
    var prog = 0;
    var tom = 0;
    for (final r in lista) {
      prog += r.tomadas + r.omitidas;
      tom += r.tomadas;
    }
    return prog == 0 ? 0 : tom * 100 / prog;
  }

  /// Devuelve paciente por id.
  Usuario? pacientePorId(String id) => puedeVerPaciente(id) ? repo.usuarioPorId(id) : null;

  // ---------------- Observaciones del profesional ----------------

  /// Devuelve observaciones que corresponde al valor indicado.
  List<Observacion> observacionesDe(String pacienteId) {
    if (!puedeVerPaciente(pacienteId)) return const <Observacion>[];
    final lista = repo.observacionesDe(pacienteId);
    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  /// Mis observaciones de [AppState].
  List<Observacion> get misObservaciones {
    final u = _usuario;
    return u == null ? const <Observacion>[] : observacionesDe(u.id);
  }

  /// Indica si puede observar.
  bool puedeObservar(String pacienteId) => _vinculosComoProfesional
      .any((v) => v.pacienteId == pacienteId && v.permiteObservaciones);

  /// Registra observación (operación de [AppState]).
  Future<String?> registrarObservacion(String pacienteId, String texto, {String? medicamentoId}) async {
    final u = _usuario;
    if (u == null || !puede(Permiso.registrarObservaciones)) {
      return 'Solo un profesional de salud puede registrar observaciones.';
    }
    if (!puedeObservar(pacienteId)) return 'Este paciente no te autorizó a registrar observaciones.';
    final t = texto.trim();
    if (t.length < 5) return 'Escribe una observación un poco más completa.';
    if (t.length > 1000) return 'La observación es muy larga (máximo 1000 caracteres).';
    final o = Observacion(
      id: generarId(),
      pacienteId: pacienteId,
      profesionalId: u.id,
      medicamentoId: medicamentoId,
      texto: t,
      fecha: _reloj(),
    );
    await repo.guardarObservacion(o);
    _evento('crear', 'observacion', o.id);
    _notificar(pacienteId, TipoNotificacion.observacion, 'Nueva observación',
        '${u.nombre} registró una observación sobre tu tratamiento.', 'observacion:${o.id}',
        referenciaId: o.id);
    notifyListeners();
    return null;
  }

  /// Devuelve nombre de usuario.
  String nombreDeUsuario(String id) => repo.usuarioPorId(id)?.nombre ?? 'Profesional';

  // ---------------- Administrador: catálogos, gamificación y configuración ----------------

  /// Catálogo medicamentos de [AppState].
  List<MedicamentoCatalogo> get catalogoMedicamentos {
    final lista = repo.catalogoMedicamentos();
    lista.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lista;
  }

  /// Catálogo activo de [AppState].
  List<MedicamentoCatalogo> get catalogoActivo =>
      catalogoMedicamentos.where((m) => m.activo).toList();

  /// Guarda medicamento catálogo.
  Future<String?> guardarMedicamentoCatalogo({
    String? id,
    required String nombre,
    required String presentacion,
    String descripcion = '',
    bool activo = true,
  }) async {
    if (!puede(Permiso.gestionarCatalogos)) return 'Solo el administrador puede editar el catálogo.';
    final n = nombre.trim();
    final p = presentacion.trim();
    if (n.length < 2) return 'Escribe el nombre del medicamento.';
    if (p.isEmpty) return 'Escribe la presentación (ej. Tableta 500 mg).';
    final repetido = repo.catalogoMedicamentos().any((m) =>
        m.id != id && m.nombre.toLowerCase() == n.toLowerCase() && m.presentacion.toLowerCase() == p.toLowerCase());
    if (repetido) return 'Ese medicamento ya está en el catálogo.';
    final m = MedicamentoCatalogo(
      id: id ?? generarId(),
      nombre: n,
      presentacion: p,
      descripcion: descripcion.trim().isEmpty ? null : descripcion.trim(),
      activo: activo,
    );
    await repo.guardarMedicamentoCatalogo(m);
    _evento(id == null ? 'crear' : 'editar', 'catalogo', m.id);
    notifyListeners();
    return null;
  }

  /// Catálogo logros de [AppState].
  List<DefinicionLogro> get catalogoLogros => repo.catalogoLogros();
  /// Catálogo recompensas de [AppState].
  List<Recompensa> get catalogoRecompensas {
    final l = repo.catalogoRecompensas();
    l.sort((a, b) => a.puntosRequeridos.compareTo(b.puntosRequeridos));
    return l;
  }

  /// Edita logro (operación de [AppState]).
  Future<String?> editarLogro(String codigo, {required int puntos, required bool activo}) async {
    if (!puede(Permiso.gestionarRecompensas)) return 'Solo el administrador puede editar logros.';
    if (puntos < 0 || puntos > 1000) return 'Los puntos deben ser de 0 a 1000.';
    final actual = repo.catalogoLogros().where((l) => l.codigo == codigo);
    if (actual.isEmpty) return 'No encontramos ese logro.';
    await repo.guardarDefinicionLogro(actual.first.copiarCon(puntos: puntos, activo: activo));
    _evento('editar', 'logro', codigo);
    notifyListeners();
    return null;
  }

  /// Edita recompensa (operación de [AppState]).
  Future<String?> editarRecompensa(String codigo, {required int puntos, required bool activo}) async {
    if (!puede(Permiso.gestionarRecompensas)) return 'Solo el administrador puede editar recompensas.';
    if (puntos < 1 || puntos > 100000) return 'Escribe un número de puntos válido.';
    final actual = repo.catalogoRecompensas().where((r) => r.codigo == codigo);
    if (actual.isEmpty) return 'No encontramos esa recompensa.';
    await repo.guardarRecompensa(actual.first.copiarCon(puntosRequeridos: puntos, activo: activo));
    _evento('editar', 'recompensa', codigo);
    notifyListeners();
    return null;
  }

  /// Guarda configuración (operación de [AppState]).
  Future<String?> guardarConfiguracion(ConfiguracionSistema nueva) async {
    if (!puede(Permiso.configurarNotificaciones)) return 'Solo el administrador puede cambiar esto.';
    await repo.guardarConfiguracionSistema(nueva);
    _evento('editar', 'configuracion');
    notifyListeners();
    return null;
  }

  /// Puntos de todos los pacientes (estadística del administrador).
  int get puntosTotalesPacientes {
    if (!puede(Permiso.verEstadisticasGlobales)) return 0;
    var total = 0;
    for (final u in repo.usuarios().where((u) => u.rol == RolUsuario.paciente)) {
      total += _calcularProgreso(u.id).puntos;
    }
    return total;
  }

  /// Cumplimiento global por día de los últimos [dias] días (administrador).
  List<ResumenDiario> cumplimientoGlobal(int dias) {
    if (!puede(Permiso.verEstadisticasGlobales)) return const <ResumenDiario>[];
    final pacientes = repo.usuarios().where((u) => u.rol == RolUsuario.paciente).toList();
    final hoy = soloFecha(_reloj());
    return [
      for (var i = dias - 1; i >= 0; i--)
        () {
          final dia = sumarDias(hoy, -i);
          var prog = 0, tom = 0, omi = 0;
          for (final p in pacientes) {
            final r = seguimiento.resumenDiario(p.id, dia);
            prog += r.programadas;
            tom += r.tomadas;
            omi += r.omitidas;
          }
          return ResumenDiario(fecha: dia, programadas: prog, tomadas: tom, omitidas: omi);
        }(),
    ];
  }

  // ---------------- Avisos ----------------

  /// La pantalla principal avisa cuando ya está en pantalla. Así un aviso nunca se abre
  /// encima de la pantalla de Inicio o del Login. No notifica a nadie.
  void listoParaAvisos(bool listo) {
    _listoParaAvisos = listo;
  }

  /// Para la demostración: muestra el aviso de la primera toma pendiente de hoy.
  Future<bool> simularAviso() async {
    final u = _usuario;
    if (u == null || !_avisos.disponible) return false;
    if (_avisoActivoTomaId != null) return true;
    final pendientes =
        tomasDe(_reloj()).where((d) => d.toma.estado == EstadoToma.pendiente).toList();
    if (pendientes.isEmpty) return false;
    _mostrarAviso(pendientes.first);
    return true;
  }

  void _mostrarAviso(TomaDetalle detalle) {
    _avisoActivoTomaId = detalle.toma.id;
    final u = _usuario;
    if (u != null) {
      _notificar(u.id, TipoNotificacion.recordatorio, 'Es hora de tu medicina',
          'Tienes una toma programada. Ábrela para registrarla.', 'toma:${detalle.toma.id}:hora',
          referenciaId: detalle.toma.id);
    }
    unawaited(_avisos.mostrar(detalle).whenComplete(() {
      _avisoActivoTomaId = null;
    }));
  }

  // ---------------- Reloj interno ----------------

  void _arrancarSeguimiento() {
    _timer?.cancel();
    unawaited(_tick());
    _timer = Timer.periodic(_intervalo, (_) => unawaited(_tick()));
  }

  /// Ejecuta ya la revisión periódica (al volver a la app o en pruebas).
  Future<void> revisarAhora() => _tick();

  /// Cada pocos segundos: crea las tomas del día, omite las vencidas (y avisa a los
  /// cuidadores) y muestra el aviso de la toma que toca.
  Future<void> _tick() async {
    final u = _usuario;
    if (u == null || _ocupado) return;
    _ocupado = true;
    try {
      final ahora = _reloj();
      var cambio = (await seguimiento.generarTomas(u.id, ahora)) > 0;

      final omision = await seguimiento.omitirVencidas(u.id, ahora);
      if (omision.tomasOmitidas > 0) cambio = true;
      _avisarPendientes(u, ahora, omision.alertas);

      if (_avisoActivoTomaId == null && _listoParaAvisos && _avisos.disponible) {
        final detalle = await seguimiento.prepararSiguienteAviso(u.id, ahora);
        if (detalle != null) {
          cambio = true;
          _mostrarAviso(detalle);
        }
      }
      if (cambio) notifyListeners();
    } finally {
      _ocupado = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_subCambios?.cancel());
    unawaited(_subAuth?.cancel());
    celebraciones.dispose();
    _timerProgramacion?.cancel();
    for (final sub in _subsPush) {
      unawaited(sub.cancel());
    }
    unawaited(_aperturas.close());
    super.dispose();
  }

  // =====================================================================
  // Versión 2.3: funciones nuevas por tipo de usuario.
  // =====================================================================
  /// Nombre de otra cuenta (para mostrar quién propuso, verificó, etc.).

  // ---------------- Paciente: medicamentos por acabarse ----------------

  /// Medicamentos activos con control de existencias que se acaban en
  /// [PreferenciasNotificacion.diasAvisoExistencias] días o menos.
  List<({Medicamento medicamento, double? dias})> get porAcabarse {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return const [];
    final limite = preferencias.diasAvisoExistencias;
    final lista = <({Medicamento medicamento, double? dias})>[];
    for (final m in repo.medicamentosDe(u.id).where((m) => m.activo && m.existencias != null)) {
      final d = m.diasDeExistencias;
      if (d != null && d <= limite) lista.add((medicamento: m, dias: d));
    }
    lista.sort((a, b) => (a.dias ?? 0).compareTo(b.dias ?? 0));
    return lista;
  }

  /// Todos los medicamentos activos con su control de existencias (lista de farmacia).
  List<({Medicamento medicamento, double? dias})> get listaFarmacia {
    final u = _usuario;
    if (u == null) return const [];
    final lista = [
      for (final m in repo.medicamentosDe(u.id).where((m) => m.activo)) (medicamento: m, dias: m.diasDeExistencias),
    ];
    lista.sort((a, b) {
      final da = a.dias ?? double.infinity;
      final db = b.dias ?? double.infinity;
      return da.compareTo(db);
    });
    return lista;
  }

  /// Texto para compartir con la farmacia o un familiar (sin datos de salud de más).
  String get textoListaFarmacia {
    final u = _usuario;
    final faltan = porAcabarse;
    final b = StringBuffer('Lista para la farmacia${u == null ? '' : ' - ${u.nombre}'}\n');
    final lista = faltan.isEmpty ? listaFarmacia : faltan;
    for (final x in lista) {
      final m = x.medicamento;
      final e = m.existencias;
      b.writeln('• ${m.nombre} (${m.dosis.texto})'
          '${e == null ? '' : ' - quedan ${e % 1 == 0 ? e.toInt() : e} ${m.dosis.unidad}'}');
    }
    return b.toString().trim();
  }

  void _avisarExistencias(Usuario u, DateTime ahora) {
    if (!preferencias.existencias) return;
    for (final x in porAcabarse) {
      final m = x.medicamento;
      final d = (x.dias ?? 0).floor();
      _notificar(
        u.id,
        TipoNotificacion.existencias,
        'Se está acabando un medicamento',
        d <= 0
            ? 'Ya no te quedan dosis de ${m.nombre}. Consíguelo pronto.'
            : 'Te quedan unos $d ${d == 1 ? 'día' : 'días'} de ${m.nombre}.',
        'existencias:${m.id}:${_claveDia(ahora)}',
        referenciaId: m.id,
      );
    }
  }

  // ---------------- Paciente: citas médicas ----------------

  /// Mis citas de [AppState].
  List<CitaMedica> get misCitas {
    final u = _usuario;
    return u == null ? const <CitaMedica>[] : repo.citasDe(u.id);
  }

  /// Próximas citas de [AppState].
  List<CitaMedica> get proximasCitas => [for (final c in misCitas) if (c.esFutura(_reloj())) c];

  /// Devuelve el error o null si se guardó.
  Future<String?> guardarCita({
    String? id,
    required DateTime fecha,
    required String motivo,
    String? profesional,
    String? lugar,
    String? notas,
  }) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return 'Solo el paciente registra sus citas.';
    String? limpio(String? t) => (t ?? '').trim().isEmpty ? null : t!.trim();
    final cita = CitaMedica(
      id: id ?? generarId(),
      pacienteId: u.id,
      fecha: fecha,
      motivo: motivo.trim(),
      profesional: limpio(profesional),
      lugar: limpio(lugar),
      notas: limpio(notas),
      creadoPorId: u.id,
    );
    final error = cita.validar();
    if (error != null) return error;
    if (id == null && !fecha.isAfter(_reloj())) return 'La cita debe ser en el futuro.';
    if (id != null && misCitas.every((c) => c.id != id)) return 'No encontramos esa cita.';
    await repo.guardarCita(cita);
    _evento(id == null ? 'crear' : 'editar', 'cita', cita.id);
    notifyListeners();
    return null;
  }

  /// Elimina cita (operación de [AppState]).
  Future<void> eliminarCita(String id) async {
    if (misCitas.every((c) => c.id != id)) return;
    await repo.eliminarCita(id);
    _evento('eliminar', 'cita', id);
    notifyListeners();
  }

  void _avisarCitas(Usuario u, DateTime ahora) {
    for (final c in repo.citasDe(u.id)) {
      if (!c.esFutura(ahora)) continue;
      final faltan = c.fecha.difference(ahora);
      final hora = formatoHora12(c.fecha.hour, c.fecha.minute);
      if (faltan <= const Duration(hours: 24)) {
        _notificar(u.id, TipoNotificacion.cita, 'Cita médica mañana',
            '${c.motivo} a las $hora${c.lugar == null ? '' : ' en ${c.lugar}'}.', 'cita:${c.id}:dia',
            referenciaId: c.id);
      }
      if (faltan <= const Duration(hours: 2)) {
        _notificar(u.id, TipoNotificacion.cita, 'Tu cita es pronto', '${c.motivo} a las $hora.', 'cita:${c.id}:horas',
            referenciaId: c.id);
      }
    }
  }

  /// Recordatorios de citas para programar en el teléfono (el día anterior a las
  /// 7 p. m. y 2 horas antes). El texto es genérico por privacidad.
  List<RecordatorioProgramado> _recordatoriosDeCitas(String pacienteId, DateTime ahora) {
    if (!preferencias.citas) return const [];
    final lista = <RecordatorioProgramado>[];
    for (final c in repo.citasDe(pacienteId)) {
      if (!c.esFutura(ahora)) continue;
      final dia = c.fecha.subtract(const Duration(days: 1));
      final previo = DateTime(dia.year, dia.month, dia.day, 19);
      final antes = c.fecha.subtract(const Duration(hours: 2));
      for (final (cuando, sufijo, texto) in [
        (previo, 'dia', 'Mañana tienes una cita médica.'),
        (antes, 'horas', 'Tu cita médica es en 2 horas.'),
      ]) {
        if (!cuando.isAfter(ahora)) continue;
        lista.add(RecordatorioProgramado(
          clave: 'cita:${c.id}:$sufijo',
          fecha: cuando,
          momento: MomentoRecordatorio.revision,
          titulo: 'MediHora',
          mensaje: texto,
          tipo: TipoNotificacion.cita,
          silencioso: false,
        ));
      }
    }
    return lista;
  }

  // ---------------- Paciente y profesional: diario de salud ----------------

  /// Quién ve el diario: el paciente y sus profesionales vinculados.
  bool puedeVerDiario(String pacienteId) {
    final u = _usuario;
    if (u == null) return false;
    if (u.id == pacienteId) return u.rol == RolUsuario.paciente;
    return u.rol == RolUsuario.profesional && puedeVerPaciente(pacienteId);
  }

  /// Devuelve registros salud.
  List<RegistroSalud> registrosSalud([String? pacienteId]) {
    final id = pacienteId ?? _usuario?.id;
    if (id == null || !puedeVerDiario(id)) return const <RegistroSalud>[];
    return repo.registrosSaludDe(id);
  }

  /// Devuelve el error o null si se guardó.
  Future<String?> guardarRegistroSalud({
    required TipoRegistroSalud tipo,
    double? valor,
    double? valor2,
    String? descripcion,
    int? intensidad,
    String? medicamentoId,
    DateTime? fecha,
  }) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return 'Solo el paciente escribe en su diario.';
    final cuando = fecha ?? _reloj();
    if (cuando.isAfter(_reloj().add(const Duration(minutes: 5)))) return 'La fecha no puede ser futura.';
    if (medicamentoId != null && medicamentoPorId(medicamentoId) == null) return 'Elige uno de tus medicamentos.';
    final r = RegistroSalud(
      id: generarId(),
      pacienteId: u.id,
      fecha: cuando,
      tipo: tipo,
      valor: tipo.esMedicion ? valor : null,
      valor2: tipo == TipoRegistroSalud.presion ? valor2 : null,
      descripcion: (descripcion ?? '').trim().isEmpty ? null : descripcion!.trim(),
      intensidad: tipo.esMedicion ? null : intensidad,
      medicamentoId: medicamentoId,
    );
    final error = r.validar();
    if (error != null) return error;
    await repo.guardarRegistroSalud(r);
    _evento('crear', 'registro_salud', r.id, tipo.clave);
    // Un efecto secundario fuerte se comparte con los profesionales vinculados
    // (en Supabase lo hace un trigger). No se dan indicaciones médicas.
    if (tipo == TipoRegistroSalud.efectoSecundario && (intensidad ?? 0) >= 4) {
      _avisarRed(u.id, TipoNotificacion.incidencia, 'Efecto secundario registrado',
          '${u.nombre} registró un efecto secundario fuerte en su diario.', 'salud:${r.id}',
          profesionales: true, cuidadores: false, referenciaId: u.id);
    }
    notifyListeners();
    return null;
  }

  /// Elimina registro salud.
  Future<void> eliminarRegistroSalud(String id) async {
    final u = _usuario;
    if (u == null || repo.registrosSaludDe(u.id).every((r) => r.id != id)) return;
    await repo.eliminarRegistroSalud(id);
    notifyListeners();
  }

  // ---------------- Paciente: modo fácil ----------------

  /// La próxima dosis pendiente de hoy (la vencida más antigua o la siguiente).
  TomaDetalle? get proximaTomaPendiente {
    final pendientes = [
      for (final d in tomasDe(_reloj()))
        if (d.toma.estado == EstadoToma.pendiente) d,
    ];
    return pendientes.isEmpty ? null : pendientes.first;
  }

  /// Teléfono de la persona en sesión (lo ven sus cuidadores para llamarle).
  Future<String?> actualizarTelefono(String telefono) async {
    final u = _usuario;
    if (u == null) return 'Inicia sesión primero.';
    final t = telefono.replaceAll(RegExp(r'[\s()-]'), '');
    if (t.isNotEmpty && !RegExp(r'^\+?\d{10,15}$').hasMatch(t)) {
      return 'Escribe un teléfono de 10 dígitos (puede llevar +52).';
    }
    final nuevo = Usuario(
      id: u.id,
      nombre: u.nombre,
      edad: u.edad,
      correo: u.correo,
      contrasenaHash: u.contrasenaHash,
      rol: u.rol,
      activo: u.activo,
      consentimientoEn: u.consentimientoEn,
      fechaNacimiento: u.fechaNacimiento,
      zonaHoraria: u.zonaHoraria,
      telefono: t.isEmpty ? null : t,
    );
    await repo.guardarUsuario(nuevo);
    _usuario = nuevo;
    notifyListeners();
    return null;
  }

  // ---------------- Cuidador ----------------

  /// El paciente autorizó a esta cuenta de cuidador a registrar sus dosis.
  bool puedeRegistrarTomasDe(String pacienteId) =>
      _vinculos.any((c) => c.usuarioId == pacienteId && c.comparte(PermisoCuidador.registrarTomas));

  /// Dosis de hoy de una persona a mi cuidado.
  List<TomaDetalle> tomasHoyDePaciente(String pacienteId) {
    if (!puedeVerPaciente(pacienteId)) return const <TomaDetalle>[];
    final hoy = _reloj();
    final lista = <TomaDetalle>[];
    for (final t in repo.tomasDe(pacienteId)) {
      if (!mismoDia(t.fechaHoraProgramada, hoy)) continue;
      final m = repo.medicamento(t.medicamentoId);
      if (m != null) lista.add(TomaDetalle(t, m));
    }
    lista.sort((a, b) => a.toma.fechaHoraProgramada.compareTo(b.toma.fechaHoraProgramada));
    return lista;
  }

  /// El cuidador marca como tomada una dosis del paciente (con su permiso).
  /// Solo dosis de hoy cuyo horario ya llegó (o falta menos de 1 hora).
  Future<String?> registrarTomaComoCuidador(String tomaId) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.cuidador) return 'Solo un cuidador puede hacer esto.';
    final t = repo.toma(tomaId);
    final m = t == null ? null : repo.medicamento(t.medicamentoId);
    if (t == null || m == null) return 'No encontramos esa dosis.';
    if (!puedeRegistrarTomasDe(m.usuarioId)) return 'El paciente no te autorizó a registrar sus dosis.';
    if (t.estado != EstadoToma.pendiente) return 'Esa dosis ya estaba registrada.';
    final ahora = _reloj();
    if (t.fechaHoraProgramada.isAfter(ahora.add(const Duration(hours: 1)))) {
      return 'Todavía no es hora de esa dosis.';
    }
    if (!mismoDia(t.fechaHoraProgramada, ahora)) return 'Solo se registran dosis de hoy.';
    final ok = await repo.registrarTomaPorCuidador(tomaId, ahora);
    if (!ok) return 'No se pudo registrar la dosis.';
    _evento('confirmar_por_cuidador', 'toma', tomaId);
    _notificar(m.usuarioId, TipoNotificacion.confirmacion, 'Dosis registrada por tu cuidador',
        '${u.nombre} registró tu dosis de ${m.nombre}.', 'cuidador:$tomaId', referenciaId: tomaId);
    notifyListeners();
    return null;
  }

  /// Semáforo de hoy para una persona a mi cuidado.
  EstadoSemaforo semaforoDe(String pacienteId) {
    final tomas = tomasHoyDePaciente(pacienteId);
    if (tomas.isEmpty) return EstadoSemaforo.sinDatos;
    final ahora = _reloj();
    if (tomas.any((d) => d.toma.estado == EstadoToma.omitida)) return EstadoSemaforo.rojo;
    final vencidas = tomas.where((d) =>
        d.toma.estado == EstadoToma.pendiente &&
        ahora.difference(d.toma.fechaHoraProgramada) > const Duration(minutes: 30));
    return vencidas.isEmpty ? EstadoSemaforo.verde : EstadoSemaforo.ambar;
  }

  /// Personas a mi cuidado, primero las que necesitan atención.
  List<Usuario> get pacientesPorSemaforo {
    const orden = [EstadoSemaforo.rojo, EstadoSemaforo.ambar, EstadoSemaforo.verde, EstadoSemaforo.sinDatos];
    final lista = [...pacientesACargo];
    lista.sort((a, b) => orden.indexOf(semaforoDe(a.id)).compareTo(orden.indexOf(semaforoDe(b.id))));
    return lista;
  }

  // ---------------- Paciente y cuidadores: notas compartidas ----------------

  /// Las notas las ven el paciente y sus cuidadores (no los profesionales).
  bool puedeVerNotas(String pacienteId) {
    final u = _usuario;
    if (u == null) return false;
    if (u.id == pacienteId) return u.rol == RolUsuario.paciente;
    return u.rol == RolUsuario.cuidador && pacientesACargo.any((p) => p.id == pacienteId);
  }

  /// Devuelve notas cuidado.
  List<NotaCuidado> notasCuidado(String pacienteId) =>
      puedeVerNotas(pacienteId) ? repo.notasCuidadoDe(pacienteId) : const <NotaCuidado>[];

  /// Agrega nota cuidado.
  Future<String?> agregarNotaCuidado(String pacienteId, String texto) async {
    final u = _usuario;
    if (u == null || !puedeVerNotas(pacienteId)) return 'No puedes escribir notas para esta persona.';
    final error = NotaCuidado.validarTexto(texto);
    if (error != null) return error;
    final nota = NotaCuidado(
      id: generarId(),
      pacienteId: pacienteId,
      autorId: u.id,
      autorNombre: u.nombre,
      texto: texto.trim(),
      fecha: _reloj(),
    );
    await repo.guardarNotaCuidado(nota);
    notifyListeners();
    return null;
  }

  // ---------------- Profesional ----------------

  /// Prioridad de seguimiento de un paciente vinculado (últimos 7 días).
  NivelRiesgo riesgoDe(String pacienteId) {
    final dias = ultimosDiasDePaciente(pacienteId, 7);
    var prog = 0;
    var tom = 0;
    var omi = 0;
    for (final r in dias) {
      prog += r.tomadas + r.omitidas;
      tom += r.tomadas;
      omi += r.omitidas;
    }
    return NivelRiesgoX.desde(programadas: prog, cumplimiento: prog == 0 ? 0 : tom * 100 / prog, omitidas: omi);
  }

  /// Pacientes vinculados ordenados por prioridad (primero los que requieren atención).
  List<Usuario> get pacientesPorRiesgo {
    final lista = [...pacientesAutorizados];
    lista.sort((a, b) {
      final r = riesgoDe(a.id).orden.compareTo(riesgoDe(b.id).orden);
      return r != 0 ? r : cumplimientoDe(a.id).compareTo(cumplimientoDe(b.id));
    });
    return lista;
  }

  /// Devuelve propuestas que corresponde al valor indicado.
  List<PropuestaCambio> propuestasDe(String pacienteId) {
    final u = _usuario;
    if (u == null || !puedeVerPaciente(pacienteId)) return const <PropuestaCambio>[];
    final todas = repo.propuestasDe(pacienteId);
    // El profesional solo ve las suyas; el paciente, todas.
    return u.rol == RolUsuario.profesional ? todas.where((p) => p.profesionalId == u.id).toList() : todas;
  }

  /// Mis propuestas pendientes.
  List<PropuestaCambio> get misPropuestasPendientes {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return const <PropuestaCambio>[];
    return [for (final p in repo.propuestasDe(u.id)) if (p.pendiente && repo.medicamento(p.medicamentoId) != null) p];
  }

  /// Mis propuestas de [AppState].
  List<PropuestaCambio> get misPropuestas {
    final u = _usuario;
    return u == null || u.rol != RolUsuario.paciente ? const <PropuestaCambio>[] : repo.propuestasDe(u.id);
  }

  /// El profesional propone un cambio. El tratamiento NO cambia hasta que el paciente lo acepte.
  Future<String?> proponerCambio({
    required String pacienteId,
    required String medicamentoId,
    required TipoPropuesta tipo,
    required String motivo,
    int? hora,
    int? minuto,
    double? cantidad,
    String? unidad,
  }) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.profesional || !puedeVerPaciente(pacienteId)) {
      return 'Solo un profesional vinculado puede proponer cambios.';
    }
    final m = repo.medicamento(medicamentoId);
    if (m == null || m.usuarioId != pacienteId || !m.activo) return 'Elige un medicamento activo del paciente.';
    final p = PropuestaCambio(
      id: generarId(),
      pacienteId: pacienteId,
      profesionalId: u.id,
      medicamentoId: medicamentoId,
      tipo: tipo,
      motivo: motivo.trim(),
      fecha: _reloj(),
      hora: hora,
      minuto: minuto,
      cantidad: cantidad,
      unidad: unidad?.trim(),
    );
    final error = p.validar();
    if (error != null) return error;
    if (repo.propuestasDe(pacienteId).any((x) => x.pendiente && x.medicamentoId == medicamentoId)) {
      return 'Ya hay una propuesta pendiente para este medicamento.';
    }
    await repo.guardarPropuesta(p);
    _evento('proponer', 'propuesta', p.id, tipo.name);
    _notificar(pacienteId, TipoNotificacion.propuesta, 'Tu profesional propone un cambio',
        '${u.nombre} propone: ${tipo.etiqueta.toLowerCase()} de ${m.nombre}. Revísalo y decide.',
        'propuesta:${p.id}', referenciaId: p.id);
    notifyListeners();
    return null;
  }

  /// El paciente acepta (se aplica el cambio) o rechaza (no cambia nada).
  Future<String?> responderPropuesta(String id, {required bool acepta}) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.paciente) return 'Solo el paciente responde las propuestas.';
    PropuestaCambio? p;
    for (final x in repo.propuestasDe(u.id)) {
      if (x.id == id) p = x;
    }
    if (p == null || !p.pendiente) return 'Esta propuesta ya no está pendiente.';
    final m = medicamentoPorId(p.medicamentoId);
    if (m == null) return 'El medicamento ya no existe.';
    if (acepta) {
      switch (p.tipo) {
        case TipoPropuesta.horario:
          final h = m.horario;
          await actualizarMedicamento(m.copiarCon(
              horario: Horario(hora: p.hora!, minuto: p.minuto!, intervaloHoras: h.intervaloHoras, frecuencia: h.frecuencia)));
        case TipoPropuesta.dosis:
          await actualizarMedicamento(m.copiarCon(dosis: Dosis(cantidad: p.cantidad!, unidad: p.unidad!)));
        case TipoPropuesta.suspender:
          await desactivarMedicamento(m.id);
      }
    }
    final respondida = p.responder(acepta, _reloj());
    await repo.guardarPropuesta(respondida);
    _evento(acepta ? 'aceptar' : 'rechazar', 'propuesta', id);
    _notificar(p.profesionalId, TipoNotificacion.propuesta,
        acepta ? 'Propuesta aceptada' : 'Propuesta rechazada',
        '${u.nombre} ${acepta ? 'aceptó' : 'no aceptó'} el cambio en ${m.nombre}.', 'propuesta:$id:respuesta',
        referenciaId: u.id);
    notifyListeners();
    return null;
  }

  /// Mis datos profesionales (cédula, especialidad y verificación).
  VerificacionProfesional? get miVerificacion {
    final u = _usuario;
    return u == null || u.rol != RolUsuario.profesional ? null : repo.verificacionDe(u.id);
  }

  /// Devuelve verificación que corresponde al valor indicado.
  VerificacionProfesional verificacionDe(String profesionalId) => repo.verificacionDe(profesionalId);

  /// Guarda datos profesional.
  Future<String?> guardarDatosProfesional({required String cedula, String? especialidad}) async {
    final v = miVerificacion;
    if (v == null) return 'Solo un profesional de salud puede hacer esto.';
    final error = VerificacionProfesional.validarCedula(cedula);
    if (error != null) return error;
    final e = (especialidad ?? '').trim();
    if (e.length > 80) return 'La especialidad es demasiado larga.';
    final nueva = v.copiarCon(cedula: cedula.trim().toUpperCase(), especialidad: e.isEmpty ? null : e);
    await repo.guardarVerificacion(nueva);
    _evento('editar', 'cedula', v.profesionalId);
    notifyListeners();
    return null;
  }

  /// Si el administrador exige verificación, un profesional sin cédula verificada no ve pacientes.
  bool get profesionalHabilitado {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.profesional) return true;
    return !configuracion.exigirVerificacion || repo.verificacionDe(u.id).verificada;
  }

  // ---------------- Administrador ----------------

  /// Profesionales registrados de [AppState].
  List<({Usuario usuario, VerificacionProfesional verificacion})> get profesionalesRegistrados {
    if (_usuario?.rol != RolUsuario.admin) return const [];
    final lista = [
      for (final u in repo.usuarios().where((u) => u.rol == RolUsuario.profesional))
        (usuario: u, verificacion: repo.verificacionDe(u.id)),
    ];
    lista.sort((a, b) {
      // Primero los que tienen cédula y esperan revisión.
      int p(VerificacionProfesional v) => v.tieneCedula && !v.verificada ? 0 : (v.verificada ? 2 : 1);
      final r = p(a.verificacion).compareTo(p(b.verificacion));
      return r != 0 ? r : a.usuario.nombre.toLowerCase().compareTo(b.usuario.nombre.toLowerCase());
    });
    return lista;
  }

  /// Verifica profesional (operación de [AppState]).
  Future<String?> verificarProfesional(String profesionalId, {bool verificar = true}) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.admin) return 'Solo el administrador verifica profesionales.';
    final v = repo.verificacionDe(profesionalId);
    if (verificar && !v.tieneCedula) return 'Este profesional aún no registra su cédula.';
    await repo.guardarVerificacion(v.verificar(u.id, _reloj(), si: verificar));
    _evento(verificar ? 'verificar' : 'quitar_verificacion', 'profesional', profesionalId);
    _notificar(profesionalId, TipoNotificacion.sistema,
        verificar ? 'Cédula verificada' : 'Verificación retirada',
        verificar
            ? 'El administrador verificó tu cédula profesional.'
            : 'El administrador retiró la verificación de tu cédula. Revisa tus datos.',
        'verificacion:$profesionalId:${verificar ? 'si' : 'no'}:${_claveDia(_reloj())}');
    notifyListeners();
    return null;
  }

  /// Anuncios de [AppState].
  List<Anuncio> get anuncios => _usuario?.rol == RolUsuario.admin ? repo.anuncios() : const <Anuncio>[];

  /// Publica un anuncio para los roles elegidos. Devuelve (error, destinatarios).
  Future<(String?, int)> publicarAnuncio(String titulo, String mensaje, Set<RolUsuario> roles) async {
    final u = _usuario;
    if (u == null || u.rol != RolUsuario.admin) return ('Solo el administrador publica anuncios.', 0);
    final error = Anuncio.validar(titulo, mensaje, roles);
    if (error != null) return (error, 0);
    final n = await repo.publicarAnuncio(Anuncio(
      id: generarId(),
      titulo: titulo.trim(),
      mensaje: mensaje.trim(),
      fecha: _reloj(),
      roles: roles,
      autorId: u.id,
    ));
    _evento('publicar', 'anuncio', null, '$n destinatarios');
    notifyListeners();
    return (null, n);
  }

  /// Cuentas por rol (solo administrador).
  Map<RolUsuario, int> get usuariosPorRol {
    if (_usuario?.rol != RolUsuario.admin) return const {};
    final m = {for (final r in RolUsuario.values) r: 0};
    for (final u in repo.usuarios()) {
      m[u.rol] = (m[u.rol] ?? 0) + 1;
    }
    return m;
  }

  /// Devuelve estadísticas notificaciones.
  Future<Map<String, int>> estadisticasNotificaciones() async {
    if (_usuario?.rol != RolUsuario.admin) return const {};
    return repo.estadisticasNotificaciones();
  }

  /// Archivo CSV para Excel. [tipo]: usuarios, bitacora o cumplimiento.
  ({String nombre, Uint8List bytes})? exportarCsv(String tipo) {
    if (_usuario?.rol != RolUsuario.admin) return null;
    final f = _claveDia(_reloj());
    switch (tipo) {
      case 'usuarios':
        return (
          nombre: 'MediHora_usuarios_$f.csv',
          bytes: ExportadorCsv.bytes(
            ['Nombre', 'Correo', 'Tipo de cuenta', 'Activa', 'Cédula verificada'],
            [
              for (final u in repo.usuarios())
                [
                  u.nombre,
                  u.correo.valor,
                  u.rol.etiqueta,
                  u.activo ? 'Sí' : 'No',
                  u.rol == RolUsuario.profesional ? (repo.verificacionDe(u.id).verificada ? 'Sí' : 'No') : '',
                ],
            ],
          ),
        );
      case 'bitacora':
        return (
          nombre: 'MediHora_bitacora_$f.csv',
          bytes: ExportadorCsv.bytes(
            ['Fecha', 'Usuario', 'Acción', 'Entidad', 'Detalle'],
            [
              for (final e in bitacora)
                [e.fecha, e.usuarioId == null ? '' : (repo.usuarioPorId(e.usuarioId!)?.nombre ?? e.usuarioId), e.accion, e.entidad, e.detalle],
            ],
          ),
        );
      case 'cumplimiento':
        return (
          nombre: 'MediHora_cumplimiento_$f.csv',
          bytes: ExportadorCsv.bytes(
            ['Fecha', 'Dosis programadas', 'Tomadas', 'Omitidas', 'Cumplimiento %'],
            [
              for (final r in cumplimientoGlobal(30))
                [_claveDia(r.fecha), r.programadas, r.tomadas, r.omitidas, r.programadas == 0 ? '' : r.porcentaje.round()],
            ],
          ),
        );
    }
    return null;
  }
}
