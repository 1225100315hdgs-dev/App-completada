import '../entities/alerta_cuidador.dart';
import '../entities/anuncio.dart';
import '../entities/cita_medica.dart';
import '../entities/nota_cuidado.dart';
import '../entities/propuesta_cambio.dart';
import '../entities/registro_salud.dart';
import '../entities/verificacion_profesional.dart';
import '../entities/consumo_agua.dart';
import '../entities/cuidador.dart';
import '../entities/evento_bitacora.dart';
import '../entities/gamificacion.dart';
import '../entities/medicamento.dart';
import '../entities/medicamento_catalogo.dart';
import '../entities/notificacion.dart';
import '../entities/observacion.dart';
import '../entities/recordatorio.dart';
import '../entities/registro_comida.dart';
import '../entities/toma.dart';
import '../entities/solicitud_seguimiento.dart';
import '../entities/usuario.dart';
import '../entities/vinculo_profesional.dart';
import '../value_objects/ajustes_avisos.dart';
import '../value_objects/configuracion_sistema.dart';
import '../value_objects/correo.dart';
import '../value_objects/preferencias_notificacion.dart';
import '../value_objects/rol.dart';

/// Patrón Repository: una sola puerta de acceso a los datos.
/// Las pantallas y la lógica no saben si vienen del celular o de internet.
abstract class MediHoraRepository {
  Future<void> inicializar();

  /// Vuelve a leer los datos de la fuente (Supabase). En el modo local no hace nada.
  Future<void> recargar();

  /// Avisa cuando otro dispositivo o usuario cambió datos (tiempo real).
  Stream<void> get cambios;

  /// true cuando los datos vienen de un servidor (Supabase).
  bool get remoto;

  /// Busca una cuenta activa por correo con el rol indicado y devuelve su nombre.
  /// Sirve para vincular cuidadores y profesionales sin exponer los datos de otras cuentas.
  Future<String?> nombreDeCuenta(Correo correo, RolUsuario rol);

  // Cuenta y sesión
  Usuario? usuarioPorCorreo(Correo correo);
  Usuario? usuarioPorId(String id);
  List<Usuario> usuarios();
  Future<void> guardarUsuario(Usuario usuario);

  /// Borra la cuenta y todo lo suyo (medicinas, tomas, cuidadores, comidas, agua, ajustes).
  Future<void> eliminarUsuario(String id);
  Usuario? usuarioEnSesion();
  Future<void> abrirSesion(String usuarioId);
  Future<void> cerrarSesion();

  // Medicamentos
  List<Medicamento> medicamentosDe(String usuarioId);
  Medicamento? medicamento(String id);
  List<Medicamento> todosLosMedicamentos();
  Future<void> guardarMedicamento(Medicamento medicamento);

  /// Borra el medicamento y, en cascada, sus tomas, recordatorios y alertas.
  Future<void> eliminarMedicamento(String id);

  // Cuidadores
  List<Cuidador> cuidadoresDe(String usuarioId);
  Cuidador? cuidador(String id);
  List<Cuidador> todosLosCuidadores();
  Future<void> guardarCuidador(Cuidador cuidador);
  /// Borra el cuidador y, en cascada, las alertas que se le enviaron.
  Future<void> eliminarCuidador(String id);

  // Tomas
  List<Toma> tomasDe(String usuarioId);
  Toma? toma(String id);
  List<Toma> todasLasTomas();
  Future<void> guardarToma(Toma toma);

  /// Solo para tomas futuras que nunca ocurrieron (al editar o desactivar un
  /// medicamento). Las tomas con historial no se borran.
  Future<void> eliminarToma(String id);

  // Recordatorios
  List<Recordatorio> recordatoriosDeUsuario(String usuarioId);
  List<Recordatorio> recordatoriosDeToma(String tomaId);
  Future<void> guardarRecordatorio(Recordatorio recordatorio);

  // Alertas a cuidadores
  List<AlertaCuidador> alertasDeToma(String tomaId);
  List<AlertaCuidador> todasLasAlertas();
  AlertaCuidador? alerta(String id);
  Future<void> guardarAlerta(AlertaCuidador alerta);

  // Ajustes de avisos a cuidadores
  AjustesAvisos ajustesAvisosDe(String usuarioId);
  Future<void> guardarAjustesAvisos(String usuarioId, AjustesAvisos ajustes);

  // Comidas
  List<RegistroComida> comidasDe(String usuarioId);
  Future<void> guardarComida(RegistroComida comida);
  Future<void> eliminarComida(String id);

  // Agua
  List<ConsumoAgua> consumosAguaDe(String usuarioId);
  Future<void> guardarConsumoAgua(ConsumoAgua consumo);
  Future<void> eliminarConsumoAgua(String id);

  /// Meta diaria en ml; si la persona no la cambió, la predeterminada.
  int metaAguaDe(String usuarioId);
  Future<void> guardarMetaAgua(String usuarioId, int mililitros);

  // Profesionales de salud vinculados y sus observaciones
  List<VinculoProfesional> vinculosProfesionalesDe(String pacienteId);
  List<VinculoProfesional> todosLosVinculosProfesionales();
  Future<void> guardarVinculoProfesional(VinculoProfesional vinculo);
  List<Observacion> observacionesDe(String pacienteId);
  Future<void> guardarObservacion(Observacion observacion);

  // Notificaciones
  List<Notificacion> notificacionesDe(String usuarioId);

  /// Devuelve false (y no guarda) si ya existe una con la misma clave para ese destinatario.
  Future<bool> guardarNotificacion(Notificacion notificacion);
  Future<void> marcarNotificacionesLeidas(String usuarioId, Iterable<String> ids);

  // Catálogos (los edita el administrador)
  List<MedicamentoCatalogo> catalogoMedicamentos();
  Future<void> guardarMedicamentoCatalogo(MedicamentoCatalogo medicamento);
  List<DefinicionLogro> catalogoLogros();
  Future<void> guardarDefinicionLogro(DefinicionLogro logro);
  List<Recompensa> catalogoRecompensas();
  Future<void> guardarRecompensa(Recompensa recompensa);

  // Configuración global y bitácora
  ConfiguracionSistema configuracionSistema();
  Future<void> guardarConfiguracionSistema(ConfiguracionSistema configuracion);
  List<EventoBitacora> bitacora();

  /// Solo agrega: la bitácora no se edita ni se borra.
  Future<void> registrarEvento(EventoBitacora evento);

  // Preferencias de notificación (personales)
  PreferenciasNotificacion preferenciasDe(String usuarioId);
  Future<void> guardarPreferencias(String usuarioId, PreferenciasNotificacion preferencias);

  // Dispositivos para push (tabla device_tokens). En el modo local no hacen nada.
  Future<void> registrarDispositivo(String token, String plataforma);
  Future<void> quitarDispositivo(String token);

  /// El dispositivo confirmó que recibió la notificación (estado "entregada").
  Future<void> confirmarEntrega(String notificacionId);

  // Incidencias y solicitudes de revisión del paciente
  List<SolicitudSeguimiento> solicitudesDe(String pacienteId);
  Future<void> guardarSolicitud(SolicitudSeguimiento solicitud);

  /// Un cuidador autorizado marca como tomada la dosis del paciente (descuenta
  /// existencias y cancela recordatorios). En Supabase lo valida una función segura.
  Future<bool> registrarTomaPorCuidador(String tomaId, DateTime ahora);

  // Citas médicas
  List<CitaMedica> citasDe(String pacienteId);
  Future<void> guardarCita(CitaMedica cita);
  Future<void> eliminarCita(String id);

  // Diario de salud (síntomas, efectos y mediciones)
  List<RegistroSalud> registrosSaludDe(String pacienteId);
  Future<void> guardarRegistroSalud(RegistroSalud registro);
  Future<void> eliminarRegistroSalud(String id);

  // Notas compartidas entre el paciente y sus cuidadores
  List<NotaCuidado> notasCuidadoDe(String pacienteId);
  Future<void> guardarNotaCuidado(NotaCuidado nota);

  // Propuestas de cambio del profesional
  List<PropuestaCambio> propuestasDe(String pacienteId);
  Future<void> guardarPropuesta(PropuestaCambio propuesta);

  // Datos y verificación de profesionales
  VerificacionProfesional verificacionDe(String profesionalId);
  Future<void> guardarVerificacion(VerificacionProfesional verificacion);

  // Anuncios del administrador
  List<Anuncio> anuncios();

  /// Guarda el anuncio y avisa a todas las cuentas activas de los roles elegidos.
  /// Devuelve a cuántas personas les llegó.
  Future<int> publicarAnuncio(Anuncio anuncio);

  /// Conteo de notificaciones por estado (para el panel del administrador).
  Future<Map<String, int>> estadisticasNotificaciones();
}
