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
  /// Inicializa (operación de [MediHoraRepository]).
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

  /// Cuenta y sesión
  Usuario? usuarioPorCorreo(Correo correo);
  /// Devuelve usuario por id.
  Usuario? usuarioPorId(String id);
  /// Devuelve usuarios (operación de [MediHoraRepository]).
  List<Usuario> usuarios();
  /// Guarda usuario (operación de [MediHoraRepository]).
  Future<void> guardarUsuario(Usuario usuario);

  /// Borra la cuenta y todo lo suyo (medicinas, tomas, cuidadores, comidas, agua, ajustes).
  Future<void> eliminarUsuario(String id);
  /// Devuelve usuario en sesión.
  Usuario? usuarioEnSesion();
  /// Abre sesión (operación de [MediHoraRepository]).
  Future<void> abrirSesion(String usuarioId);
  /// Cierra la sesión actual.
  Future<void> cerrarSesion();

  /// Medicamentos
  List<Medicamento> medicamentosDe(String usuarioId);
  /// Devuelve medicamento (operación de [MediHoraRepository]).
  Medicamento? medicamento(String id);
  /// Devuelve todos los medicamentos.
  List<Medicamento> todosLosMedicamentos();
  /// Guarda medicamento (operación de [MediHoraRepository]).
  Future<void> guardarMedicamento(Medicamento medicamento);

  /// Borra el medicamento y, en cascada, sus tomas, recordatorios y alertas.
  Future<void> eliminarMedicamento(String id);

  /// Cuidadores
  List<Cuidador> cuidadoresDe(String usuarioId);
  /// Devuelve cuidador (operación de [MediHoraRepository]).
  Cuidador? cuidador(String id);
  /// Devuelve todos los cuidadores.
  List<Cuidador> todosLosCuidadores();
  /// Guarda cuidador (operación de [MediHoraRepository]).
  Future<void> guardarCuidador(Cuidador cuidador);
  /// Borra el cuidador y, en cascada, las alertas que se le enviaron.
  Future<void> eliminarCuidador(String id);

  /// Tomas
  List<Toma> tomasDe(String usuarioId);
  /// Devuelve toma (operación de [MediHoraRepository]).
  Toma? toma(String id);
  /// Devuelve todas las tomas.
  List<Toma> todasLasTomas();
  /// Guarda toma (operación de [MediHoraRepository]).
  Future<void> guardarToma(Toma toma);

  /// Solo para tomas futuras que nunca ocurrieron (al editar o desactivar un
  /// medicamento). Las tomas con historial no se borran.
  Future<void> eliminarToma(String id);

  /// Recordatorios
  List<Recordatorio> recordatoriosDeUsuario(String usuarioId);
  /// Devuelve recordatorios de toma.
  List<Recordatorio> recordatoriosDeToma(String tomaId);
  /// Guarda recordatorio (operación de [MediHoraRepository]).
  Future<void> guardarRecordatorio(Recordatorio recordatorio);

  /// Alertas a cuidadores
  List<AlertaCuidador> alertasDeToma(String tomaId);
  /// Devuelve todas las alertas.
  List<AlertaCuidador> todasLasAlertas();
  /// Devuelve alerta (operación de [MediHoraRepository]).
  AlertaCuidador? alerta(String id);
  /// Guarda alerta (operación de [MediHoraRepository]).
  Future<void> guardarAlerta(AlertaCuidador alerta);

  /// Ajustes de avisos a cuidadores
  AjustesAvisos ajustesAvisosDe(String usuarioId);
  /// Guarda ajustes avisos.
  Future<void> guardarAjustesAvisos(String usuarioId, AjustesAvisos ajustes);

  /// Comidas
  List<RegistroComida> comidasDe(String usuarioId);
  /// Guarda comida (operación de [MediHoraRepository]).
  Future<void> guardarComida(RegistroComida comida);
  /// Elimina comida (operación de [MediHoraRepository]).
  Future<void> eliminarComida(String id);

  /// Agua
  List<ConsumoAgua> consumosAguaDe(String usuarioId);
  /// Guarda consumo agua.
  Future<void> guardarConsumoAgua(ConsumoAgua consumo);
  /// Elimina consumo agua.
  Future<void> eliminarConsumoAgua(String id);

  /// Meta diaria en ml; si la persona no la cambió, la predeterminada.
  int metaAguaDe(String usuarioId);
  /// Guarda meta agua.
  Future<void> guardarMetaAgua(String usuarioId, int mililitros);

  /// Profesionales de salud vinculados y sus observaciones
  List<VinculoProfesional> vinculosProfesionalesDe(String pacienteId);
  /// Devuelve todos los vínculos profesionales.
  List<VinculoProfesional> todosLosVinculosProfesionales();
  /// Guarda vínculo profesional.
  Future<void> guardarVinculoProfesional(VinculoProfesional vinculo);
  /// Devuelve observaciones que corresponde al valor indicado.
  List<Observacion> observacionesDe(String pacienteId);
  /// Guarda observación (operación de [MediHoraRepository]).
  Future<void> guardarObservacion(Observacion observacion);

  /// Notificaciones
  List<Notificacion> notificacionesDe(String usuarioId);

  /// Devuelve false (y no guarda) si ya existe una con la misma clave para ese destinatario.
  Future<bool> guardarNotificacion(Notificacion notificacion);
  /// Marca notificaciones leidas.
  Future<void> marcarNotificacionesLeidas(String usuarioId, Iterable<String> ids);

  /// Catálogos (los edita el administrador)
  List<MedicamentoCatalogo> catalogoMedicamentos();
  /// Guarda medicamento catálogo.
  Future<void> guardarMedicamentoCatalogo(MedicamentoCatalogo medicamento);
  /// Devuelve catálogo logros.
  List<DefinicionLogro> catalogoLogros();
  /// Guarda definición logro.
  Future<void> guardarDefinicionLogro(DefinicionLogro logro);
  /// Devuelve catálogo recompensas.
  List<Recompensa> catalogoRecompensas();
  /// Guarda recompensa (operación de [MediHoraRepository]).
  Future<void> guardarRecompensa(Recompensa recompensa);

  /// Configuración global y bitácora
  ConfiguracionSistema configuracionSistema();
  /// Guarda configuración sistema.
  Future<void> guardarConfiguracionSistema(ConfiguracionSistema configuracion);
  /// Devuelve bitácora (operación de [MediHoraRepository]).
  List<EventoBitacora> bitacora();

  /// Solo agrega: la bitácora no se edita ni se borra.
  Future<void> registrarEvento(EventoBitacora evento);

  /// Preferencias de notificación (personales)
  PreferenciasNotificacion preferenciasDe(String usuarioId);
  /// Guarda preferencias (operación de [MediHoraRepository]).
  Future<void> guardarPreferencias(String usuarioId, PreferenciasNotificacion preferencias);

  /// Dispositivos para push (tabla device_tokens). En el modo local no hacen nada.
  Future<void> registrarDispositivo(String token, String plataforma);
  /// Quita dispositivo (operación de [MediHoraRepository]).
  Future<void> quitarDispositivo(String token);

  /// El dispositivo confirmó que recibió la notificación (estado "entregada").
  Future<void> confirmarEntrega(String notificacionId);

  /// Incidencias y solicitudes de revisión del paciente
  List<SolicitudSeguimiento> solicitudesDe(String pacienteId);
  /// Guarda solicitud (operación de [MediHoraRepository]).
  Future<void> guardarSolicitud(SolicitudSeguimiento solicitud);

  /// Un cuidador autorizado marca como tomada la dosis del paciente (descuenta
  /// existencias y cancela recordatorios). En Supabase lo valida una función segura.
  Future<bool> registrarTomaPorCuidador(String tomaId, DateTime ahora);

  /// Citas médicas
  List<CitaMedica> citasDe(String pacienteId);
  /// Guarda cita (operación de [MediHoraRepository]).
  Future<void> guardarCita(CitaMedica cita);
  /// Elimina cita (operación de [MediHoraRepository]).
  Future<void> eliminarCita(String id);

  /// Diario de salud (síntomas, efectos y mediciones)
  List<RegistroSalud> registrosSaludDe(String pacienteId);
  /// Guarda registro salud.
  Future<void> guardarRegistroSalud(RegistroSalud registro);
  /// Elimina registro salud.
  Future<void> eliminarRegistroSalud(String id);

  /// Notas compartidas entre el paciente y sus cuidadores
  List<NotaCuidado> notasCuidadoDe(String pacienteId);
  /// Guarda nota cuidado.
  Future<void> guardarNotaCuidado(NotaCuidado nota);

  /// Propuestas de cambio del profesional
  List<PropuestaCambio> propuestasDe(String pacienteId);
  /// Guarda propuesta (operación de [MediHoraRepository]).
  Future<void> guardarPropuesta(PropuestaCambio propuesta);

  /// Datos y verificación de profesionales
  VerificacionProfesional verificacionDe(String profesionalId);
  /// Guarda verificación (operación de [MediHoraRepository]).
  Future<void> guardarVerificacion(VerificacionProfesional verificacion);

  /// Anuncios del administrador
  List<Anuncio> anuncios();

  /// Guarda el anuncio y avisa a todas las cuentas activas de los roles elegidos.
  /// Devuelve a cuántas personas les llegó.
  Future<int> publicarAnuncio(Anuncio anuncio);

  /// Conteo de notificaciones por estado (para el panel del administrador).
  Future<Map<String, int>> estadisticasNotificaciones();
}
