/// Nombres de las rutas de la app (se registran en main.dart).
const String rutaRegistro = '/registro';

/// Paciente
const String rutaNuevaMedicina = '/nueva-medicina';

/// Recibe como argumento (opcional) el id del cuidador que se va a editar.
const String rutaNuevoCuidador = '/nuevo-cuidador';
/// Ruta confirmación.
const String rutaConfirmacion = '/confirmacion';

// Cuidador

/// Recibe como argumento el id de la alerta.
const String rutaAtenderAlerta = '/cuidador/atender';

// Administrador

/// Recibe como argumento el id del usuario.
const String rutaEditarUsuario = '/admin/editar-usuario';

// Paciente: pantallas que se abren desde "Hoy" y desde Medicamentos

/// Recibe como argumento (opcional) el id del medicamento que se va a editar.
/// (Es la misma ruta [rutaNuevaMedicina].)

/// Recibe como argumento el id del medicamento.
const String rutaDetalleMedicamento = '/medicamento';
/// Ruta agenda tomas.
const String rutaAgendaTomas = '/tomas';
/// Ruta recordatorios.
const String rutaRecordatorios = '/recordatorios';
/// Ruta alertas.
const String rutaAlertas = '/alertas';
/// Ruta config avisos.
const String rutaConfigAvisos = '/config-avisos';
/// Ruta agua.
const String rutaAgua = '/agua';
/// Ruta comidas.
const String rutaComidas = '/comidas';

/// Nuevas secciones (versión 2)
const String rutaProgreso = '/progreso';
/// Ruta notificaciones.
const String rutaNotificaciones = '/notificaciones';
/// Ruta cuidadores.
const String rutaCuidadores = '/cuidadores';
/// Ruta profesionales.
const String rutaProfesionales = '/profesionales';

/// Recibe como argumento el id del paciente (cuidador o profesional autorizado).
const String rutaSeguimientoPaciente = '/paciente';

/// Administrador
const String rutaAdminCatalogo = '/admin/catalogo';
/// Ruta admin gamificacion.
const String rutaAdminGamificacion = '/admin/logros';
/// Ruta admin bitácora.
const String rutaAdminBitacora = '/admin/bitacora';
/// Ruta admin roles.
const String rutaAdminRoles = '/admin/roles';
/// Ruta admin notificaciones.
const String rutaAdminNotificaciones = '/admin/notificaciones';
/// Ruta preferencias notificaciones.
const String rutaPreferenciasNotificaciones = '/notificaciones/ajustes';
/// Ruta exportar datos.
const String rutaExportarDatos = '/configuracion/exportar';

/// Versión 2.3
const String rutaCitas = '/citas';
/// Ruta diario salud (argumento opcional: id del paciente (profesional)).
const String rutaDiarioSalud = '/salud'; // argumento opcional: id del paciente (profesional)
/// Ruta farmacia.
const String rutaFarmacia = '/farmacia';

/// Tarjeta de emergencia médica con código QR (versión 2.5).
const String rutaTarjetaEmergencia = '/tarjeta-emergencia';

/// Ruta de la pantalla «Preparar viaje».
const String rutaViaje = '/viaje';

/// Ruta de la pantalla «¿Ya me lo tomé?».
const String rutaYaTome = '/ya-tome';

/// Ruta de la pantalla «Preguntas para mi médico».
const String rutaPreguntasMedico = '/preguntas-medico';

/// Ruta de la lista de surtido del cuidador.
const String rutaSurtidoCuidador = '/cuidador/surtido';

/// Ruta de los patrones de cumplimiento de un paciente (argumento: id del paciente).
const String rutaPatrones = '/paciente/patrones';

/// Ruta de las cuentas sin actividad (administrador).
const String rutaAdminInactividad = '/admin/inactividad';

/// Ruta del asistente de voz.
const String rutaAsistenteVoz = '/asistente';

/// Ruta de la guía para llenar el pastillero.
const String rutaPastillero = '/pastillero';
/// Ruta notas cuidado (argumento: id del paciente).
const String rutaNotasCuidado = '/notas'; // argumento: id del paciente
/// Ruta propuestas.
const String rutaPropuestas = '/propuestas';
/// Ruta proponer cambio (argumento: (pacienteId, medicamentoId)).
const String rutaProponerCambio = '/profesional/proponer'; // argumento: (pacienteId, medicamentoId)
/// Ruta admin estadísticas.
const String rutaAdminEstadisticas = '/admin/estadisticas';
/// Ruta admin anuncios.
const String rutaAdminAnuncios = '/admin/anuncios';
/// Ruta admin profesionales.
const String rutaAdminProfesionales = '/admin/profesionales';

/// Escanear una receta con la cámara para llenar los datos.
const String rutaEscanearReceta = '/medicinas/receta';
