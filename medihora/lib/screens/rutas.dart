/// Nombres de las rutas de la app (se registran en main.dart).
const String rutaRegistro = '/registro';

// Paciente
const String rutaNuevaMedicina = '/nueva-medicina';

/// Recibe como argumento (opcional) el id del cuidador que se va a editar.
const String rutaNuevoCuidador = '/nuevo-cuidador';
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
const String rutaAgendaTomas = '/tomas';
const String rutaRecordatorios = '/recordatorios';
const String rutaAlertas = '/alertas';
const String rutaConfigAvisos = '/config-avisos';
const String rutaAgua = '/agua';
const String rutaComidas = '/comidas';

// Nuevas secciones (versión 2)
const String rutaProgreso = '/progreso';
const String rutaNotificaciones = '/notificaciones';
const String rutaCuidadores = '/cuidadores';
const String rutaProfesionales = '/profesionales';

/// Recibe como argumento el id del paciente (cuidador o profesional autorizado).
const String rutaSeguimientoPaciente = '/paciente';

// Administrador
const String rutaAdminCatalogo = '/admin/catalogo';
const String rutaAdminGamificacion = '/admin/logros';
const String rutaAdminBitacora = '/admin/bitacora';
const String rutaAdminRoles = '/admin/roles';
const String rutaAdminNotificaciones = '/admin/notificaciones';
const String rutaPreferenciasNotificaciones = '/notificaciones/ajustes';
const String rutaExportarDatos = '/configuracion/exportar';

// Versión 2.3
const String rutaCitas = '/citas';
const String rutaDiarioSalud = '/salud'; // argumento opcional: id del paciente (profesional)
const String rutaFarmacia = '/farmacia';
const String rutaNotasCuidado = '/notas'; // argumento: id del paciente
const String rutaPropuestas = '/propuestas';
const String rutaProponerCambio = '/profesional/proponer'; // argumento: (pacienteId, medicamentoId)
const String rutaAdminEstadisticas = '/admin/estadisticas';
const String rutaAdminAnuncios = '/admin/anuncios';
const String rutaAdminProfesionales = '/admin/profesionales';

/// Escanear una receta con la cámara para llenar los datos.
const String rutaEscanearReceta = '/medicinas/receta';
