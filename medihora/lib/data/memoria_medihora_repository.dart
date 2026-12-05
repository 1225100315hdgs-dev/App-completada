import '../domain/entities/alerta_cuidador.dart';
import '../domain/entities/anuncio.dart';
import '../domain/entities/cita_medica.dart';
import '../domain/entities/nota_cuidado.dart';
import '../domain/entities/propuesta_cambio.dart';
import '../domain/entities/registro_salud.dart';
import '../domain/entities/verificacion_profesional.dart';
import '../domain/entities/consumo_agua.dart';
import 'dart:async';

import '../domain/entities/cuidador.dart';
import '../domain/entities/evento_bitacora.dart';
import '../domain/entities/gamificacion.dart';
import '../domain/entities/medicamento.dart';
import '../domain/entities/medicamento_catalogo.dart';
import '../domain/entities/notificacion.dart';
import '../domain/entities/observacion.dart';
import '../domain/entities/recordatorio.dart';
import '../domain/entities/registro_comida.dart';
import '../domain/entities/toma.dart';
import '../domain/entities/solicitud_seguimiento.dart';
import '../domain/entities/usuario.dart';
import '../domain/entities/vinculo_profesional.dart';
import '../domain/repositories/medihora_repository.dart';
import '../domain/value_objects/ajustes_avisos.dart';
import '../domain/value_objects/configuracion_sistema.dart';
import '../domain/value_objects/correo.dart';
import '../domain/value_objects/preferencias_notificacion.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/rol.dart';
import '../domain/value_objects/resumen_agua.dart';
import 'mappers.dart';

/// Implementación en memoria. También sirve para pruebas (no toca el disco).
/// Las lecturas son síncronas (caché en memoria); las escrituras llaman a [persistir].
class MemoriaMediHoraRepository implements MediHoraRepository {
  final Map<String, Usuario> _usuarios = {};
  final Map<String, Medicamento> _medicamentos = {};
  final Map<String, Cuidador> _cuidadores = {};
  final Map<String, Toma> _tomas = {};
  final Map<String, Recordatorio> _recordatorios = {};
  final Map<String, AlertaCuidador> _alertas = {};
  final Map<String, RegistroComida> _comidas = {};
  final Map<String, ConsumoAgua> _consumosAgua = {};
  final Map<String, int> _metasAgua = {};
  final Map<String, AjustesAvisos> _ajustesAvisos = {};
  final Map<String, VinculoProfesional> _vinculosProf = {};
  final Map<String, Observacion> _observaciones = {};
  final Map<String, Notificacion> _notificaciones = {};
  final Map<String, MedicamentoCatalogo> _catalogo = {};
  final Map<String, DefinicionLogro> _logros = {
    for (final l in logrosPredeterminados) l.codigo: l,
  };
  final Map<String, Recompensa> _recompensas = {
    for (final r in recompensasPredeterminadas) r.codigo: r,
  };
  ConfiguracionSistema _configuracion = const ConfiguracionSistema();
  final List<EventoBitacora> _bitacora = [];
  final Map<String, PreferenciasNotificacion> _preferencias = {};
  final Map<String, SolicitudSeguimiento> _solicitudes = {};
  final Map<String, CitaMedica> _citas = {};
  final Map<String, RegistroSalud> _registrosSalud = {};
  final Map<String, NotaCuidado> _notasCuidado = {};
  final Map<String, PropuestaCambio> _propuestas = {};
  final Map<String, VerificacionProfesional> _verificaciones = {};
  final Map<String, Anuncio> _anuncios = {};

  /// Tokens registrados (solo para pruebas; en el modo local no hay push).
  final Map<String, String> dispositivos = {};

  /// Notificaciones que el dispositivo confirmó como entregadas.
  final Set<String> entregadas = {};
  String? _sesionUsuarioId;

  /// Máximo de eventos que se guardan en el dispositivo.
  static const int maxEventosLocales = 500;

  /// Gancho para que las subclases guarden los cambios. Aquí no hace nada.
  Future<void> persistir() async {}

  @override
  Future<void> inicializar() async {}

  @override
  Future<void> recargar() async {}

  @override
  Stream<void> get cambios => const Stream<void>.empty();

  @override
  bool get remoto => false;

  /// Borra todo lo que está en memoria (lo usa el repositorio de Supabase al recargar).
  void vaciarCache() {
    _usuarios.clear();
    _medicamentos.clear();
    _cuidadores.clear();
    _tomas.clear();
    _recordatorios.clear();
    _alertas.clear();
    _comidas.clear();
    _consumosAgua.clear();
    _metasAgua.clear();
    _ajustesAvisos.clear();
    _vinculosProf.clear();
    _observaciones.clear();
    _notificaciones.clear();
    _catalogo.clear();
    _bitacora.clear();
    _preferencias.clear();
    _solicitudes.clear();
    _citas.clear();
    _registrosSalud.clear();
    _notasCuidado.clear();
    _propuestas.clear();
    _verificaciones.clear();
    _anuncios.clear();
  }

  @override
  Future<String?> nombreDeCuenta(Correo correo, RolUsuario rol) async {
    final u = usuarioPorCorreo(correo);
    if (u == null || u.rol != rol || !u.activo) return null;
    return u.nombre;
  }

  // ---------------- Cuenta y sesión ----------------
  @override
  Usuario? usuarioPorCorreo(Correo correo) {
    for (final u in _usuarios.values) {
      if (u.correo == correo) return u;
    }
    return null;
  }

  @override
  Usuario? usuarioPorId(String id) => _usuarios[id];

  @override
  List<Usuario> usuarios() => _usuarios.values.toList();

  @override
  Future<void> guardarUsuario(Usuario usuario) async {
    _usuarios[usuario.id] = usuario;
    await persistir();
  }

  @override
  Future<void> eliminarUsuario(String id) async {
    final idsMeds =
        _medicamentos.values.where((m) => m.usuarioId == id).map((m) => m.id).toSet();
    final idsTomas = _tomas.values
        .where((t) => idsMeds.contains(t.medicamentoId))
        .map((t) => t.id)
        .toSet();
    final idsCuidadores =
        _cuidadores.values.where((c) => c.usuarioId == id).map((c) => c.id).toSet();
    _alertas.removeWhere(
        (_, a) => idsTomas.contains(a.tomaId) || idsCuidadores.contains(a.cuidadorId));
    _recordatorios.removeWhere((_, r) => idsTomas.contains(r.tomaId));
    _tomas.removeWhere((_, t) => idsTomas.contains(t.id));
    _medicamentos.removeWhere((_, m) => idsMeds.contains(m.id));
    _cuidadores.removeWhere((_, c) => idsCuidadores.contains(c.id));
    _comidas.removeWhere((_, c) => c.usuarioId == id);
    _consumosAgua.removeWhere((_, c) => c.usuarioId == id);
    _metasAgua.remove(id);
    _ajustesAvisos.remove(id);
    _vinculosProf.removeWhere((_, v) => v.pacienteId == id);
    _observaciones.removeWhere((_, o) => o.pacienteId == id || o.profesionalId == id);
    _notificaciones.removeWhere((_, n) => n.usuarioId == id);
    _preferencias.remove(id);
    _solicitudes.removeWhere((_, x) => x.pacienteId == id);
    _citas.removeWhere((_, x) => x.pacienteId == id);
    _registrosSalud.removeWhere((_, x) => x.pacienteId == id);
    _notasCuidado.removeWhere((_, x) => x.pacienteId == id);
    _propuestas.removeWhere((_, x) => x.pacienteId == id || x.profesionalId == id);
    _verificaciones.remove(id);
    _usuarios.remove(id);
    if (_sesionUsuarioId == id) _sesionUsuarioId = null;
    await persistir();
  }

  @override
  Usuario? usuarioEnSesion() {
    final id = _sesionUsuarioId;
    return id == null ? null : _usuarios[id];
  }

  @override
  Future<void> abrirSesion(String usuarioId) async {
    _sesionUsuarioId = usuarioId;
    await persistir();
  }

  @override
  Future<void> cerrarSesion() async {
    _sesionUsuarioId = null;
    await persistir();
  }

  // ---------------- Medicamentos ----------------
  @override
  List<Medicamento> medicamentosDe(String usuarioId) =>
      _medicamentos.values.where((m) => m.usuarioId == usuarioId).toList();

  @override
  Medicamento? medicamento(String id) => _medicamentos[id];

  @override
  List<Medicamento> todosLosMedicamentos() => _medicamentos.values.toList();

  @override
  Future<void> guardarMedicamento(Medicamento medicamento) async {
    _medicamentos[medicamento.id] = medicamento;
    await persistir();
  }

  @override
  Future<void> eliminarMedicamento(String id) async {
    _medicamentos.remove(id);
    final idsTomas =
        _tomas.values.where((t) => t.medicamentoId == id).map((t) => t.id).toSet();
    _tomas.removeWhere((_, t) => idsTomas.contains(t.id));
    _recordatorios.removeWhere((_, r) => idsTomas.contains(r.tomaId));
    _alertas.removeWhere((_, a) => idsTomas.contains(a.tomaId));
    await persistir();
  }

  // ---------------- Cuidadores ----------------
  @override
  List<Cuidador> cuidadoresDe(String usuarioId) =>
      _cuidadores.values.where((c) => c.usuarioId == usuarioId).toList();

  @override
  Cuidador? cuidador(String id) => _cuidadores[id];

  @override
  List<Cuidador> todosLosCuidadores() => _cuidadores.values.toList();

  @override
  Future<void> guardarCuidador(Cuidador cuidador) async {
    _cuidadores[cuidador.id] = cuidador;
    await persistir();
  }

  @override
  Future<void> eliminarCuidador(String id) async {
    _cuidadores.remove(id);
    // Una alerta no puede quedar apuntando a un cuidador que ya no existe.
    _alertas.removeWhere((_, a) => a.cuidadorId == id);
    await persistir();
  }

  // ---------------- Tomas ----------------
  @override
  List<Toma> tomasDe(String usuarioId) {
    final ids = medicamentosDe(usuarioId).map((m) => m.id).toSet();
    return _tomas.values.where((t) => ids.contains(t.medicamentoId)).toList();
  }

  @override
  Toma? toma(String id) => _tomas[id];

  @override
  List<Toma> todasLasTomas() => _tomas.values.toList();

  @override
  Future<void> guardarToma(Toma toma) async {
    _tomas[toma.id] = toma;
    await persistir();
  }

  @override
  Future<void> eliminarToma(String id) async {
    _tomas.remove(id);
    _recordatorios.removeWhere((_, r) => r.tomaId == id);
    _alertas.removeWhere((_, a) => a.tomaId == id);
    await persistir();
  }

  // ---------------- Ajustes de avisos ----------------
  @override
  AjustesAvisos ajustesAvisosDe(String usuarioId) =>
      _ajustesAvisos[usuarioId] ?? const AjustesAvisos();

  @override
  Future<void> guardarAjustesAvisos(
      String usuarioId, AjustesAvisos ajustes) async {
    _ajustesAvisos[usuarioId] = ajustes;
    await persistir();
  }

  // ---------------- Recordatorios ----------------
  @override
  List<Recordatorio> recordatoriosDeUsuario(String usuarioId) {
    final ids = tomasDe(usuarioId).map((t) => t.id).toSet();
    return _recordatorios.values.where((r) => ids.contains(r.tomaId)).toList();
  }

  @override
  List<Recordatorio> recordatoriosDeToma(String tomaId) =>
      _recordatorios.values.where((r) => r.tomaId == tomaId).toList();

  @override
  Future<void> guardarRecordatorio(Recordatorio recordatorio) async {
    _recordatorios[recordatorio.id] = recordatorio;
    await persistir();
  }

  // ---------------- Alertas ----------------
  @override
  List<AlertaCuidador> alertasDeToma(String tomaId) =>
      _alertas.values.where((a) => a.tomaId == tomaId).toList();

  @override
  List<AlertaCuidador> todasLasAlertas() => _alertas.values.toList();

  @override
  AlertaCuidador? alerta(String id) => _alertas[id];

  @override
  Future<void> guardarAlerta(AlertaCuidador alerta) async {
    _alertas[alerta.id] = alerta;
    await persistir();
  }

  // ---------------- Comidas ----------------
  @override
  List<RegistroComida> comidasDe(String usuarioId) =>
      _comidas.values.where((c) => c.usuarioId == usuarioId).toList();

  @override
  Future<void> guardarComida(RegistroComida comida) async {
    _comidas[comida.id] = comida;
    await persistir();
  }

  @override
  Future<void> eliminarComida(String id) async {
    _comidas.remove(id);
    await persistir();
  }

  // ---------------- Agua ----------------
  @override
  List<ConsumoAgua> consumosAguaDe(String usuarioId) =>
      _consumosAgua.values.where((c) => c.usuarioId == usuarioId).toList();

  @override
  Future<void> guardarConsumoAgua(ConsumoAgua consumo) async {
    _consumosAgua[consumo.id] = consumo;
    await persistir();
  }

  @override
  Future<void> eliminarConsumoAgua(String id) async {
    _consumosAgua.remove(id);
    await persistir();
  }

  @override
  int metaAguaDe(String usuarioId) =>
      _metasAgua[usuarioId] ?? metaAguaPorDefectoMl;

  @override
  Future<void> guardarMetaAgua(String usuarioId, int mililitros) async {
    _metasAgua[usuarioId] = mililitros;
    await persistir();
  }

  // ---------------- Profesionales y observaciones ----------------
  @override
  List<VinculoProfesional> vinculosProfesionalesDe(String pacienteId) =>
      _vinculosProf.values.where((v) => v.pacienteId == pacienteId).toList();

  @override
  List<VinculoProfesional> todosLosVinculosProfesionales() => _vinculosProf.values.toList();

  @override
  Future<void> guardarVinculoProfesional(VinculoProfesional vinculo) async {
    _vinculosProf[vinculo.id] = vinculo;
    await persistir();
  }

  @override
  List<Observacion> observacionesDe(String pacienteId) =>
      _observaciones.values.where((o) => o.pacienteId == pacienteId).toList();

  @override
  Future<void> guardarObservacion(Observacion observacion) async {
    _observaciones[observacion.id] = observacion;
    await persistir();
  }

  // ---------------- Notificaciones ----------------
  @override
  List<Notificacion> notificacionesDe(String usuarioId) =>
      _notificaciones.values.where((n) => n.usuarioId == usuarioId).toList();

  @override
  Future<bool> guardarNotificacion(Notificacion notificacion) async {
    final existe = _notificaciones.values.any(
        (n) => n.usuarioId == notificacion.usuarioId && n.clave == notificacion.clave);
    if (existe) return false;
    _notificaciones[notificacion.id] = notificacion;
    await persistir();
    return true;
  }

  @override
  Future<void> marcarNotificacionesLeidas(String usuarioId, Iterable<String> ids) async {
    var cambio = false;
    for (final id in ids) {
      final n = _notificaciones[id];
      if (n != null && n.usuarioId == usuarioId && !n.leida) {
        _notificaciones[id] = n.marcarLeida();
        cambio = true;
      }
    }
    if (cambio) await persistir();
  }

  // ---------------- Catálogos ----------------
  @override
  List<MedicamentoCatalogo> catalogoMedicamentos() => _catalogo.values.toList();

  @override
  Future<void> guardarMedicamentoCatalogo(MedicamentoCatalogo medicamento) async {
    _catalogo[medicamento.id] = medicamento;
    await persistir();
  }

  @override
  List<DefinicionLogro> catalogoLogros() => _logros.values.toList();

  @override
  Future<void> guardarDefinicionLogro(DefinicionLogro logro) async {
    _logros[logro.codigo] = logro;
    await persistir();
  }

  @override
  List<Recompensa> catalogoRecompensas() => _recompensas.values.toList();

  @override
  Future<void> guardarRecompensa(Recompensa recompensa) async {
    _recompensas[recompensa.codigo] = recompensa;
    await persistir();
  }

  // ---------------- Configuración y bitácora ----------------
  @override
  ConfiguracionSistema configuracionSistema() => _configuracion;

  @override
  Future<void> guardarConfiguracionSistema(ConfiguracionSistema configuracion) async {
    _configuracion = configuracion;
    await persistir();
  }

  @override
  List<EventoBitacora> bitacora() => List<EventoBitacora>.unmodifiable(_bitacora);

  @override
  Future<void> registrarEvento(EventoBitacora evento) async {
    _bitacora.add(evento);
    if (_bitacora.length > maxEventosLocales) {
      _bitacora.removeRange(0, _bitacora.length - maxEventosLocales);
    }
    await persistir();
  }

  // ---------------- Preferencias, dispositivos y solicitudes ----------------
  @override
  PreferenciasNotificacion preferenciasDe(String usuarioId) =>
      _preferencias[usuarioId] ?? const PreferenciasNotificacion();

  @override
  Future<void> guardarPreferencias(String usuarioId, PreferenciasNotificacion preferencias) async {
    _preferencias[usuarioId] = preferencias;
    await persistir();
  }

  @override
  Future<void> registrarDispositivo(String token, String plataforma) async {
    dispositivos[token] = plataforma;
  }

  @override
  Future<void> quitarDispositivo(String token) async {
    dispositivos.remove(token);
  }

  @override
  Future<void> confirmarEntrega(String notificacionId) async {
    final n = _notificaciones[notificacionId];
    if (n == null || n.leida) return;
    entregadas.add(notificacionId);
    _notificaciones[notificacionId] = Notificacion(
      id: n.id,
      usuarioId: n.usuarioId,
      tipo: n.tipo,
      titulo: n.titulo,
      mensaje: n.mensaje,
      fecha: n.fecha,
      clave: n.clave,
      referenciaId: n.referenciaId,
      estado: EstadoNotificacion.entregada,
    );
    await persistir();
  }

  @override
  List<SolicitudSeguimiento> solicitudesDe(String pacienteId) =>
      _solicitudes.values.where((x) => x.pacienteId == pacienteId).toList();

  @override
  Future<void> guardarSolicitud(SolicitudSeguimiento solicitud) async {
    _solicitudes[solicitud.id] = solicitud;
    await persistir();
  }

  /// ---------------- JSON ----------------
  Map<String, dynamic> aJson() => {
        'usuarios': _usuarios.values.map(usuarioAMapa).toList(),
        'sesion': _sesionUsuarioId,
        'medicamentos': _medicamentos.values.map(medicamentoAMapa).toList(),
        'cuidadores': _cuidadores.values.map(cuidadorAMapa).toList(),
        'tomas': _tomas.values.map(tomaAMapa).toList(),
        'recordatorios': _recordatorios.values.map(recordatorioAMapa).toList(),
        'alertas': _alertas.values.map(alertaAMapa).toList(),
        'comidas': _comidas.values.map(comidaAMapa).toList(),
        'consumosAgua': _consumosAgua.values.map(consumoAguaAMapa).toList(),
        'metasAgua': Map<String, int>.from(_metasAgua),
        'vinculosProfesionales': _vinculosProf.values.map(vinculoProfesionalAMapa).toList(),
        'observaciones': _observaciones.values.map(observacionAMapa).toList(),
        'notificaciones': _notificaciones.values.map(notificacionAMapa).toList(),
        'catalogo': _catalogo.values.map(catalogoAMapa).toList(),
        'logros': _logros.values.map(logroAMapa).toList(),
        'recompensas': _recompensas.values.map(recompensaAMapa).toList(),
        'configuracion': configuracionAMapa(_configuracion),
        'bitacora': _bitacora.map(eventoAMapa).toList(),
        'preferencias': {for (final e in _preferencias.entries) e.key: preferenciasAMapa(e.value)},
        'solicitudes': _solicitudes.values.map(solicitudAMapa).toList(),
        'citas': _citas.values.map(citaAMapa).toList(),
        'registrosSalud': _registrosSalud.values.map(registroSaludAMapa).toList(),
        'notasCuidado': _notasCuidado.values.map(notaCuidadoAMapa).toList(),
        'propuestas': _propuestas.values.map(propuestaAMapa).toList(),
        'verificaciones': _verificaciones.values.map(verificacionAMapa).toList(),
        'anuncios': _anuncios.values.map(anuncioAMapa).toList(),
        'ajustesAvisos': {
          for (final e in _ajustesAvisos.entries)
            e.key: {
              'avisarSiOmitida': e.value.avisarSiOmitida,
              'avisarSiSinConfirmar': e.value.avisarSiSinConfirmar,
            },
        },
      };

  List<Map<String, dynamic>> _lista(Object? v) => ((v as List<dynamic>?) ?? const <dynamic>[])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  /// Carga desde json.
  void cargarDesdeJson(Map<String, dynamic> json) {
    _usuarios.clear();
    for (final m in _lista(json['usuarios'])) {
      final u = usuarioDeMapa(m);
      _usuarios[u.id] = u;
    }
    _sesionUsuarioId = json['sesion'] as String?;

    _medicamentos.clear();
    for (final m in _lista(json['medicamentos'])) {
      final x = medicamentoDeMapa(m);
      _medicamentos[x.id] = x;
    }
    _cuidadores.clear();
    for (final m in _lista(json['cuidadores'])) {
      final x = cuidadorDeMapa(m);
      _cuidadores[x.id] = x;
    }
    _tomas.clear();
    for (final m in _lista(json['tomas'])) {
      final x = tomaDeMapa(m);
      _tomas[x.id] = x;
    }
    _recordatorios.clear();
    for (final m in _lista(json['recordatorios'])) {
      final x = recordatorioDeMapa(m);
      _recordatorios[x.id] = x;
    }
    _alertas.clear();
    for (final m in _lista(json['alertas'])) {
      final x = alertaDeMapa(m);
      _alertas[x.id] = x;
    }
    _comidas.clear();
    for (final m in _lista(json['comidas'])) {
      final x = comidaDeMapa(m);
      _comidas[x.id] = x;
    }
    _consumosAgua.clear();
    for (final m in _lista(json['consumosAgua'])) {
      final x = consumoAguaDeMapa(m);
      _consumosAgua[x.id] = x;
    }
    _metasAgua.clear();
    final metas = json['metasAgua'];
    if (metas is Map) {
      metas.forEach((k, v) {
        if (v is num) _metasAgua[k as String] = v.toInt();
      });
    }
    _ajustesAvisos.clear();
    final ajustes = json['ajustesAvisos'];
    if (ajustes is Map) {
      ajustes.forEach((k, v) {
        if (v is Map) {
          _ajustesAvisos[k as String] = AjustesAvisos(
            avisarSiOmitida: v['avisarSiOmitida'] as bool? ?? true,
            avisarSiSinConfirmar: v['avisarSiSinConfirmar'] as bool? ?? false,
          );
        }
      });
    }
      _vinculosProf.clear();
    for (final m in _lista(json['vinculosProfesionales'])) {
      final x = vinculoProfesionalDeMapa(m);
      _vinculosProf[x.id] = x;
    }
    _observaciones.clear();
    for (final m in _lista(json['observaciones'])) {
      final x = observacionDeMapa(m);
      _observaciones[x.id] = x;
    }
    _notificaciones.clear();
    for (final m in _lista(json['notificaciones'])) {
      final x = notificacionDeMapa(m);
      _notificaciones[x.id] = x;
    }
    _catalogo.clear();
    for (final m in _lista(json['catalogo'])) {
      final x = catalogoDeMapa(m);
      _catalogo[x.id] = x;
    }
    // Los catálogos de gamificación conservan los predeterminados si no hay datos guardados.
    for (final m in _lista(json['logros'])) {
      final x = logroDeMapa(m);
      _logros[x.codigo] = x;
    }
    for (final m in _lista(json['recompensas'])) {
      final x = recompensaDeMapa(m);
      _recompensas[x.codigo] = x;
    }
    final conf = json['configuracion'];
    if (conf is Map) {
      _configuracion = configuracionDeMapa(Map<String, dynamic>.from(conf));
    }
    _bitacora
      ..clear()
      ..addAll(_lista(json['bitacora']).map(eventoDeMapa));
    _preferencias.clear();
    final prefs = json['preferencias'];
    if (prefs is Map) {
      prefs.forEach((k, v) {
        if (v is Map) _preferencias[k as String] = preferenciasDeMapa(Map<String, dynamic>.from(v));
      });
    }
    _solicitudes.clear();
    for (final m in _lista(json['solicitudes'])) {
      final x = solicitudDeMapa(m);
      _solicitudes[x.id] = x;
    }
    _citas
      ..clear()
      ..addEntries(_lista(json['citas']).map(citaDeMapa).map((x) => MapEntry(x.id, x)));
    _registrosSalud
      ..clear()
      ..addEntries(_lista(json['registrosSalud']).map(registroSaludDeMapa).map((x) => MapEntry(x.id, x)));
    _notasCuidado
      ..clear()
      ..addEntries(_lista(json['notasCuidado']).map(notaCuidadoDeMapa).map((x) => MapEntry(x.id, x)));
    _propuestas
      ..clear()
      ..addEntries(_lista(json['propuestas']).map(propuestaDeMapa).map((x) => MapEntry(x.id, x)));
    _verificaciones
      ..clear()
      ..addEntries(_lista(json['verificaciones']).map(verificacionDeMapa).map((x) => MapEntry(x.profesionalId, x)));
    _anuncios
      ..clear()
      ..addEntries(_lista(json['anuncios']).map(anuncioDeMapa).map((x) => MapEntry(x.id, x)));
  }

  @override
  Future<bool> registrarTomaPorCuidador(String tomaId, DateTime ahora) async {
    final t = _tomas[tomaId];
    if (t == null || t.estado != EstadoToma.pendiente) return false;
    _tomas[tomaId] = t.copyWith(
      estado: EstadoToma.tomada,
      fechaHoraConfirmacion: ahora,
      origenConfirmacion: OrigenConfirmacion.cuidador,
    );
    final m = _medicamentos[t.medicamentoId];
    final e = m?.existencias;
    if (m != null && e != null) {
      final r = e - m.dosis.cantidad;
      _medicamentos[m.id] = m.copiarCon(existencias: r < 0 ? 0 : r);
    }
    for (final r in _recordatorios.values.where((r) => r.tomaId == tomaId).toList()) {
      if (r.estado == EstadoRecordatorio.programado) {
        _recordatorios[r.id] = r.copyWith(estado: EstadoRecordatorio.cancelado);
      } else if (r.estado == EstadoRecordatorio.enviado) {
        _recordatorios[r.id] = r.copyWith(estado: EstadoRecordatorio.atendido);
      }
    }
    await persistir();
    return true;
  }

  // ---------------- Citas ----------------
  @override
  List<CitaMedica> citasDe(String pacienteId) =>
      _citas.values.where((c) => c.pacienteId == pacienteId).toList()..sort((a, b) => a.fecha.compareTo(b.fecha));

  @override
  Future<void> guardarCita(CitaMedica cita) async {
    _citas[cita.id] = cita;
    await persistir();
  }

  @override
  Future<void> eliminarCita(String id) async {
    _citas.remove(id);
    await persistir();
  }

  // ---------------- Diario de salud ----------------
  @override
  List<RegistroSalud> registrosSaludDe(String pacienteId) =>
      _registrosSalud.values.where((r) => r.pacienteId == pacienteId).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  @override
  Future<void> guardarRegistroSalud(RegistroSalud registro) async {
    _registrosSalud[registro.id] = registro;
    await persistir();
  }

  @override
  Future<void> eliminarRegistroSalud(String id) async {
    _registrosSalud.remove(id);
    await persistir();
  }

  // ---------------- Notas del cuidado ----------------
  @override
  List<NotaCuidado> notasCuidadoDe(String pacienteId) =>
      _notasCuidado.values.where((n) => n.pacienteId == pacienteId).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  @override
  Future<void> guardarNotaCuidado(NotaCuidado nota) async {
    _notasCuidado[nota.id] = nota;
    await persistir();
  }

  // ---------------- Propuestas ----------------
  @override
  List<PropuestaCambio> propuestasDe(String pacienteId) =>
      _propuestas.values.where((p) => p.pacienteId == pacienteId).toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  @override
  Future<void> guardarPropuesta(PropuestaCambio propuesta) async {
    _propuestas[propuesta.id] = propuesta;
    await persistir();
  }

  // ---------------- Profesionales ----------------
  @override
  VerificacionProfesional verificacionDe(String profesionalId) =>
      _verificaciones[profesionalId] ?? VerificacionProfesional(profesionalId: profesionalId);

  @override
  Future<void> guardarVerificacion(VerificacionProfesional verificacion) async {
    _verificaciones[verificacion.profesionalId] = verificacion;
    await persistir();
  }

  // ---------------- Anuncios ----------------
  @override
  List<Anuncio> anuncios() => _anuncios.values.toList()..sort((a, b) => b.fecha.compareTo(a.fecha));

  @override
  Future<int> publicarAnuncio(Anuncio anuncio) async {
    var n = 0;
    for (final u in _usuarios.values) {
      if (!u.activo || !anuncio.roles.contains(u.rol)) continue;
      final ok = await guardarNotificacion(Notificacion(
        id: 'anuncio-${anuncio.id}-${u.id}',
        usuarioId: u.id,
        tipo: TipoNotificacion.anuncio,
        titulo: anuncio.titulo,
        mensaje: anuncio.mensaje,
        fecha: anuncio.fecha,
        clave: 'anuncio:${anuncio.id}',
        referenciaId: anuncio.id,
      ));
      if (ok) n++;
    }
    _anuncios[anuncio.id] = Anuncio(
      id: anuncio.id,
      titulo: anuncio.titulo,
      mensaje: anuncio.mensaje,
      fecha: anuncio.fecha,
      roles: anuncio.roles,
      autorId: anuncio.autorId,
      destinatarios: n,
    );
    await persistir();
    return n;
  }

  /// Guarda el anuncio sin volver a notificar (lo usa Supabase al recargar).
  Future<void> guardarAnuncioEnCache(Anuncio anuncio) async {
    _anuncios[anuncio.id] = anuncio;
  }

  @override
  Future<Map<String, int>> estadisticasNotificaciones() async {
    final conteo = <String, int>{for (final e in EstadoNotificacion.values) e.name: 0};
    for (final n in _notificaciones.values) {
      conteo[n.estado.name] = (conteo[n.estado.name] ?? 0) + 1;
    }
    return conteo;
  }
}
