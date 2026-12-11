import 'package:flutter/widgets.dart';

import 'admin_bitacora_screen.dart';
import 'admin_catalogo_screen.dart';
import 'admin_gamificacion_screen.dart';
import 'admin_inactividad_screen.dart';
import 'admin_notificaciones_screen.dart';
import 'admin_roles_screen.dart';
import 'agua_screen.dart';
import 'alertas_screen.dart';
import 'asistente_voz_screen.dart';
import 'atender_alerta_screen.dart';
import 'comidas_screen.dart';
import 'config_avisos_screen.dart';
import 'confirmacion_screen.dart';
import 'cuidadores_screen.dart';
import 'detalle_medicamento_screen.dart';
import 'editar_usuario_screen.dart';
import 'notificaciones_screen.dart';
import 'nueva_medicina_screen.dart';
import 'nuevo_cuidador_screen.dart';
import 'admin_anuncios_screen.dart';
import 'admin_estadisticas_screen.dart';
import 'admin_profesionales_screen.dart';
import 'citas_screen.dart';
import 'diario_salud_screen.dart';
import 'escanear_receta_screen.dart';
import 'exportar_datos_screen.dart';
import 'farmacia_screen.dart';
import 'notas_cuidado_screen.dart';
import 'pastillero_screen.dart';
import 'patrones_screen.dart';
import 'preguntas_medico_screen.dart';
import 'propuestas_screen.dart';
import 'proponer_cambio_screen.dart';
import 'preferencias_notificaciones_screen.dart';
import 'profesionales_screen.dart';
import 'progreso_screen.dart';
import 'recordatorios_screen.dart';
import 'registro_screen.dart';
import 'rutas.dart';
import 'seguimiento_paciente_screen.dart';
import 'surtido_cuidador_screen.dart';
import 'tarjeta_emergencia_screen.dart';
import 'viaje_screen.dart';
import 'ya_tome_screen.dart';
import 'tomas_screen.dart';

/// Todas las rutas con nombre de la app.
final Map<String, WidgetBuilder> rutasDeLaApp = {
  rutaRegistro: (_) => const RegistroScreen(),
  rutaNotificaciones: (_) => const NotificacionesScreen(),
  rutaPreferenciasNotificaciones: (_) => const PreferenciasNotificacionesScreen(),
  rutaExportarDatos: (_) => const ExportarDatosScreen(),
  rutaCitas: (_) => const CitasScreen(),
  rutaEscanearReceta: (_) => const EscanearRecetaScreen(),
  rutaDiarioSalud: (_) => const DiarioSaludScreen(),
  rutaFarmacia: (_) => const FarmaciaScreen(),
  rutaTarjetaEmergencia: (_) => const TarjetaEmergenciaScreen(),
  rutaViaje: (_) => const ViajeScreen(),
  rutaYaTome: (_) => const YaTomeScreen(),
  rutaPreguntasMedico: (_) => const PreguntasMedicoScreen(),
  rutaSurtidoCuidador: (_) => const SurtidoCuidadorScreen(),
  rutaPatrones: (_) => const PatronesScreen(),
  rutaAdminInactividad: (_) => const AdminInactividadScreen(),
  rutaAsistenteVoz: (_) => const AsistenteVozScreen(),
  rutaPastillero: (_) => const PastilleroScreen(),
  rutaNotasCuidado: (_) => const NotasCuidadoScreen(),
  rutaPropuestas: (_) => const PropuestasScreen(),
  rutaProponerCambio: (_) => const ProponerCambioScreen(),
  rutaAdminEstadisticas: (_) => const AdminEstadisticasScreen(),
  rutaAdminAnuncios: (_) => const AdminAnunciosScreen(),
  rutaAdminProfesionales: (_) => const AdminProfesionalesScreen(),
  // Paciente
  rutaNuevaMedicina: (_) => const NuevaMedicinaScreen(),
  rutaNuevoCuidador: (_) => const NuevoCuidadorScreen(),
  rutaConfirmacion: (_) => const ConfirmacionScreen(),
  rutaDetalleMedicamento: (_) => const DetalleMedicamentoScreen(),
  rutaAgendaTomas: (_) => const TomasScreen(),
  rutaRecordatorios: (_) => const RecordatoriosScreen(),
  rutaAlertas: (_) => const AlertasScreen(),
  rutaConfigAvisos: (_) => const ConfigAvisosScreen(),
  rutaAgua: (_) => const AguaScreen(conVolver: true),
  rutaComidas: (_) => const ComidasScreen(conVolver: true),
  rutaProgreso: (_) => const ProgresoScreen(conVolver: true),
  rutaCuidadores: (_) => const CuidadoresScreen(conVolver: true),
  rutaProfesionales: (_) => const ProfesionalesScreen(),
  // Cuidador y profesional
  rutaAtenderAlerta: (_) => const AtenderAlertaScreen(),
  rutaSeguimientoPaciente: (_) => const SeguimientoPacienteScreen(),
  // Administrador
  rutaEditarUsuario: (_) => const EditarUsuarioScreen(),
  rutaAdminCatalogo: (_) => const AdminCatalogoScreen(),
  rutaAdminGamificacion: (_) => const AdminGamificacionScreen(),
  rutaAdminBitacora: (_) => const AdminBitacoraScreen(conVolver: true),
  rutaAdminRoles: (_) => const AdminRolesScreen(),
  rutaAdminNotificaciones: (_) => const AdminNotificacionesScreen(),
};
