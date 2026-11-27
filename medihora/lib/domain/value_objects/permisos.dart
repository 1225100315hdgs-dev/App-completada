import 'rol.dart';

/// Acciones del sistema. Cada rol tiene un conjunto fijo de permisos.
/// Se revisan en AppState (cliente) y se repiten como políticas RLS en Supabase.
enum Permiso {
  gestionarMisMedicamentos,
  registrarMisTomas,
  verMiProgreso,
  vincularCuidadoresYProfesionales,
  verPacientesVinculados,
  atenderAlertas,
  verTratamientosAutorizados,
  registrarObservaciones,
  gestionarUsuarios,
  gestionarCatalogos,
  gestionarRecompensas,
  configurarNotificaciones,
  verBitacora,
  verEstadisticasGlobales,
}

extension PermisoX on Permiso {
  String get etiqueta {
    switch (this) {
      case Permiso.gestionarMisMedicamentos:
        return 'Gestionar sus medicamentos y horarios';
      case Permiso.registrarMisTomas:
        return 'Registrar dosis tomadas u omitidas';
      case Permiso.verMiProgreso:
        return 'Ver su progreso, puntos y logros';
      case Permiso.vincularCuidadoresYProfesionales:
        return 'Autorizar cuidadores y profesionales';
      case Permiso.verPacientesVinculados:
        return 'Ver pacientes que lo autorizaron';
      case Permiso.atenderAlertas:
        return 'Atender alertas de dosis pendientes';
      case Permiso.verTratamientosAutorizados:
        return 'Consultar tratamientos e historial autorizados';
      case Permiso.registrarObservaciones:
        return 'Registrar observaciones del tratamiento';
      case Permiso.gestionarUsuarios:
        return 'Gestionar usuarios y roles';
      case Permiso.gestionarCatalogos:
        return 'Gestionar el catálogo de medicamentos';
      case Permiso.gestionarRecompensas:
        return 'Administrar logros y recompensas';
      case Permiso.configurarNotificaciones:
        return 'Configurar notificaciones del sistema';
      case Permiso.verBitacora:
        return 'Supervisar la bitácora de actividad';
      case Permiso.verEstadisticasGlobales:
        return 'Ver estadísticas generales';
    }
  }
}

const Map<RolUsuario, Set<Permiso>> permisosPorRol = {
  RolUsuario.paciente: {
    Permiso.gestionarMisMedicamentos,
    Permiso.registrarMisTomas,
    Permiso.verMiProgreso,
    Permiso.vincularCuidadoresYProfesionales,
  },
  RolUsuario.cuidador: {
    Permiso.verPacientesVinculados,
    Permiso.atenderAlertas,
    Permiso.verTratamientosAutorizados,
  },
  RolUsuario.profesional: {
    Permiso.verPacientesVinculados,
    Permiso.verTratamientosAutorizados,
    Permiso.registrarObservaciones,
  },
  RolUsuario.admin: {
    Permiso.gestionarUsuarios,
    Permiso.gestionarCatalogos,
    Permiso.gestionarRecompensas,
    Permiso.configurarNotificaciones,
    Permiso.verBitacora,
    Permiso.verEstadisticasGlobales,
  },
};

bool tienePermiso(RolUsuario? rol, Permiso permiso) =>
    rol != null && (permisosPorRol[rol]?.contains(permiso) ?? false);
